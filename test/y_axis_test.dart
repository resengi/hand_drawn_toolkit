import 'dart:ui' show PictureRecorder;

import 'package:flutter_test/flutter_test.dart';
import 'package:hand_drawn_toolkit/hand_drawn_toolkit.dart';
import 'package:hand_drawn_toolkit/src/hand_drawn_constants.dart'
    show chartYAxisTitleGap, chartYLabelGap;
import 'package:material_ui/material_ui.dart';

import 'test_utils.dart';

// ── Fixtures ───────────────────────────────────────────────────────────────

const _red = Color(0xFFD9534F);
const _blue = Color(0xFF337AB7);

double _wave(double x) => x * 10;
double _twenty(double x) => 20;
String _mm(double v) => '${v.round()} mm';
String _millimetres(double v) => '${v.round()} millimetres';
String _wideFifty(double v) => v == 50 ? 'fifty units' : '${v.round()}';

/// A left series rising from 0 to 25 on the left scale (0–25) and a
/// series on [rightSide] rising from 50 to 100 on the right scale.
LineChartData _data({
  RightYAxis? right = const RightYAxis(min: 0, max: 100),
  YAxisSide rightSide = YAxisSide.right,
}) => LineChartData(
  minX: 0,
  maxX: 10,
  minY: 0,
  maxY: 25,
  rightYAxis: right,
  series: [
    const LineSeriesData(
      name: 'Left',
      color: _red,
      points: [LinePoint(x: 0, y: 0), LinePoint(x: 10, y: 25)],
    ),
    LineSeriesData(
      name: 'Right',
      color: _blue,
      yAxis: rightSide,
      points: const [LinePoint(x: 0, y: 50), LinePoint(x: 10, y: 100)],
    ),
  ],
);

HandDrawnLineChartPainter _painter(
  LineChartData data, {
  GridConfig grid = GridConfig.standard,
  ChartLegendConfig legendConfig = ChartLegendConfig.inlineBottom,
  bool clipToChartArea = false,
}) => HandDrawnLineChartPainter(
  data: data,
  grid: grid,
  irregularity: 0,
  legendConfig: legendConfig,
  clipToChartArea: clipToChartArea,
);

Rect _chartArea(LineChartData data, {ChartLegendConfig? legendConfig}) =>
    _painter(
      data,
      legendConfig: legendConfig ?? ChartLegendConfig.inlineBottom,
    ).computeLayout(kChartTestSize).chartArea;

/// Paints [painter] at [kChartTestSize] and returns its legend area.
Rect _paintAndGetLegendArea(HandDrawnLineChartPainter painter) {
  painter.paint(Canvas(PictureRecorder()), kChartTestSize);
  return painter.frame.legendArea;
}

/// A small rect in [painter]'s chart area at [fraction] of its height up
/// from the bottom and [across] of its width from the left (the center by
/// default).
Rect _probe(
  HandDrawnLineChartPainter painter,
  double fraction, {
  double across = 0.5,
}) {
  final area = painter.computeLayout(kChartTestSize).chartArea;
  final y = area.bottom - area.height * fraction;
  final x = area.left + area.width * across;
  return Rect.fromLTRB(x - 5, y - 2, x + 5, y + 2);
}

Future<int> _inkInRect(HandDrawnLineChartPainter painter, Rect rect) async {
  final w = kChartTestSize.width.toInt();
  final pixels = await rasterize(
    (canvas) => painter.paint(canvas, kChartTestSize),
    w,
    kChartTestSize.height.toInt(),
  );
  int count = 0;
  for (int y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
    for (int x = rect.left.ceil(); x < rect.right.floor(); x++) {
      if (alphaAt(pixels, w, x, y) > 0) count++;
    }
  }
  return count;
}

void main() {
  // ══════════════════════════════════════════════════════════════════════
  // DATA
  // ══════════════════════════════════════════════════════════════════════

  group('Right Y axis data', () {
    test('series default to the left axis and charts to no right axis', () {
      const point = LineSeriesData(name: 'a', color: _red, points: []);
      const function = FunctionSeriesData(
        name: 'f',
        color: _red,
        function: _wave,
      );
      const chart = LineChartData(
        series: [],
        minX: 0,
        maxX: 1,
        minY: 0,
        maxY: 1,
      );
      expect(point.yAxis, YAxisSide.left);
      expect(function.yAxis, YAxisSide.left);
      expect(chart.rightYAxis, isNull);
    });

    test('RightYAxis equality and hashCode cover every field', () {
      const a = RightYAxis(min: 0, max: 100, label: 'mm', valueFormatter: _mm);
      const same = RightYAxis(
        min: 0,
        max: 100,
        label: 'mm',
        valueFormatter: _mm,
      );
      expect(a, same);
      expect(a.hashCode, same.hashCode);
      expect(a == a.copyWith(min: 1), isFalse);
      expect(a == a.copyWith(max: 99), isFalse);
      expect(a == a.copyWith(label: 'cm'), isFalse);
      expect(a == a.copyWith(valueFormatter: _millimetres), isFalse);
    });

    test('RightYAxis.copyWith replaces only the given fields', () {
      const a = RightYAxis(min: 0, max: 100, label: 'mm', valueFormatter: _mm);
      final b = a.copyWith(max: 200);
      expect(b.min, 0);
      expect(b.max, 200);
      expect(b.label, 'mm');
      expect(b.valueFormatter, _mm);
    });

    test('series equality includes yAxis', () {
      const left = LineSeriesData(name: 'a', color: _red, points: []);
      const right = LineSeriesData(
        name: 'a',
        color: _red,
        points: [],
        yAxis: YAxisSide.right,
      );
      expect(left == right, isFalse);
      expect(left.hashCode == right.hashCode, isFalse);

      const fLeft = FunctionSeriesData(name: 'f', color: _red, function: _wave);
      const fRight = FunctionSeriesData(
        name: 'f',
        color: _red,
        function: _wave,
        yAxis: YAxisSide.right,
      );
      expect(fLeft == fRight, isFalse);
    });

    test(
      'LineChartData equality, hashCode and copyWith include rightYAxis',
      () {
        final a = _data();
        expect(a, _data());
        expect(a.hashCode, _data().hashCode);
        expect(a == _data(right: const RightYAxis(min: 0, max: 200)), isFalse);
        expect(a.copyWith(title: 'x').rightYAxis, a.rightYAxis);
        expect(
          a.copyWith(rightYAxis: const RightYAxis(min: 5, max: 6)).rightYAxis,
          const RightYAxis(min: 5, max: 6),
        );
      },
    );
  });

  // ══════════════════════════════════════════════════════════════════════
  // VALIDATION
  // ══════════════════════════════════════════════════════════════════════

  group('Right Y axis validation', () {
    test(
      'a point series on the right without rightYAxis throws, naming it',
      () {
        expect(
          () => _painter(_data(right: null)),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.message,
              'message',
              contains('"Right"'),
            ),
          ),
        );
      },
    );

    test('a function series on the right without rightYAxis throws', () {
      const data = LineChartData(
        series: [],
        minX: 0,
        maxX: 10,
        minY: 0,
        maxY: 10,
        functionSeries: [
          FunctionSeriesData(
            name: 'f',
            color: _red,
            function: _wave,
            yAxis: YAxisSide.right,
          ),
        ],
      );
      expect(() => _painter(data), throwsArgumentError);
    });

    test('rightYAxis min must not exceed max', () {
      expect(
        () => _painter(_data(right: const RightYAxis(min: 10, max: 0))),
        throwsArgumentError,
      );
    });

    test('rightYAxis bounds must be finite', () {
      for (final bad in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(
          () => _painter(_data(right: RightYAxis(min: 0, max: bad))),
          throwsArgumentError,
          reason: 'max = $bad',
        );
        expect(
          () => _painter(_data(right: RightYAxis(min: bad, max: 100))),
          throwsArgumentError,
          reason: 'min = $bad',
        );
      }
    });

    test('a right axis with no series on it still reserves its band', () {
      final data = _data(rightSide: YAxisSide.left);
      final withAxis = _chartArea(data);
      final without = _chartArea(_data(right: null, rightSide: YAxisSide.left));
      expect(withAxis.right, lessThan(without.right));
    });

    test('min == max puts right-axis points at the vertical center', () {
      final layout = _painter(_data(right: const RightYAxis(min: 50, max: 50)))
          .computeLayout(kChartTestSize);
      final right = layout.points.where((p) => p.yAxis == YAxisSide.right);
      for (final p in right) {
        expect(p.center.dy, closeTo(layout.chartArea.center.dy, 0.001));
      }
    });
  });

  // ══════════════════════════════════════════════════════════════════════
  // LAYOUT
  // ══════════════════════════════════════════════════════════════════════

  group('Left Y axis band', () {
    const style = HandDrawnDefaults.chartLabelStyle;
    const padding = HandDrawnDefaults.chartPadding;
    // With yDivisions: 2 over 0–100, _wideFifty labels the ticks "0",
    // "fifty units" and "100": the widest label is in the middle.
    final fiftyWidth = layoutText('fifty units', style).width;

    LineChartData leftOnly({String? yAxisLabel}) => LineChartData(
      minX: 0,
      maxX: 10,
      minY: 0,
      maxY: 100,
      yAxisLabel: yAxisLabel,
      yValueFormatter: _wideFifty,
      series: const [
        LineSeriesData(
          name: 'Left',
          color: _red,
          points: [LinePoint(x: 0, y: 0), LinePoint(x: 10, y: 100)],
        ),
      ],
    );

    Rect leftOnlyArea({
      String? yAxisLabel,
      EdgeInsets padding = HandDrawnDefaults.chartPadding,
    }) => HandDrawnLineChartPainter(
      data: leftOnly(yAxisLabel: yAxisLabel),
      yDivisions: 2,
      padding: padding,
    ).computeLayout(kChartTestSize).chartArea;

    test('the band takes the label gap plus the widest tick label', () {
      expect(
        leftOnlyArea().left,
        closeTo(padding.left + chartYLabelGap + fiftyWidth, 0.001),
      );
    });

    test('a title widens the band by the title gap and its height', () {
      final title = layoutText('Temperature (°C)', style);
      expect(
        leftOnlyArea(yAxisLabel: 'Temperature (°C)').left - leftOnlyArea().left,
        closeTo(chartYAxisTitleGap + title.height, 0.001),
      );
    });

    test('padding.left is an outer margin beyond the band', () {
      final wide = leftOnlyArea(padding: const EdgeInsets.all(40));
      expect(
        wide.left - leftOnlyArea().left,
        closeTo(40 - padding.left, 0.001),
      );
    });

    test('bar charts measure the band from their tick labels', () {
      final area = HandDrawnBarChartPainter(
        data: const BarChartData(
          minY: 0,
          maxY: 100,
          yValueFormatter: _wideFifty,
          bars: [
            BarGroup(
              label: 'A',
              segments: [BarSegment(category: 'a', value: 40, color: _red)],
            ),
          ],
        ),
        yDivisions: 2,
      ).computeLayout(kChartTestSize).chartArea;
      expect(
        area.left,
        closeTo(padding.left + chartYLabelGap + fiftyWidth, 0.001),
      );
    });

    test('scatter plots measure the band from their tick labels', () {
      final area = HandDrawnScatterPlotPainter(
        data: const ScatterPlotData(
          minX: 0,
          maxX: 10,
          minY: 0,
          maxY: 100,
          yValueFormatter: _wideFifty,
          points: [ScatterPoint(x: 5, y: 40)],
        ),
        yDivisions: 2,
      ).computeLayout(kChartTestSize).chartArea;
      expect(
        area.left,
        closeTo(padding.left + chartYLabelGap + fiftyWidth, 0.001),
      );
    });

    test('an overlay right legend never covers the left axis labels', () {
      // A chart 20 px wider than its padding and left band: less room
      // than the legend's entries need.
      final band = chartYLabelGap + layoutText('100 millimetres', style).width;
      final size = Size(padding.horizontal + band + 20, 300);
      final painter = HandDrawnLineChartPainter(
        data: const LineChartData(
          minX: 0,
          maxX: 10,
          minY: 0,
          maxY: 100,
          yValueFormatter: _millimetres,
          series: [
            LineSeriesData(name: 'First', color: _red, points: []),
            LineSeriesData(name: 'Second', color: _blue, points: []),
          ],
        ),
        legendConfig: ChartLegendConfig.externalRightBoxed.copyWith(
          reserveSpace: false,
        ),
      );
      painter.paint(Canvas(PictureRecorder()), size);
      final frame = painter.frame;
      expect(
        frame.legendLayout!.size.width,
        greaterThan(frame.legendArea.width),
      );
      expect(frame.legendArea.left, closeTo(frame.chartArea.left, 0.001));
    });

    test('left labels wider than the chart fail the layout assertion', () {
      final painter = HandDrawnLineChartPainter(
        data: leftOnly(yAxisLabel: 'Temperature (°C)'),
        yDivisions: 2,
      );
      final band =
          chartYLabelGap +
          fiftyWidth +
          chartYAxisTitleGap +
          layoutText('Temperature (°C)', style).height;
      expect(
        () => painter.paint(
          Canvas(PictureRecorder()),
          Size(padding.horizontal + band - 1, 300),
        ),
        throwsAssertionError,
      );
    });

    test('tick labels and title paint inside the padded bounds', () async {
      final painter = HandDrawnLineChartPainter(
        data: leftOnly(yAxisLabel: 'Temperature (°C)'),
        yDivisions: 2,
        irregularity: 0,
      );
      final area = painter.computeLayout(kChartTestSize).chartArea;
      final margin = Rect.fromLTRB(0, 0, padding.left, kChartTestSize.height);
      final band = Rect.fromLTRB(
        padding.left,
        area.top,
        area.left - 1,
        area.bottom,
      );
      expect(await _inkInRect(painter, margin), 0);
      expect(await _inkInRect(painter, band), greaterThan(0));
    });

    test(
      'the title sits at the band outer edge, centered on the chart',
      () async {
        final painter = HandDrawnLineChartPainter(
          data: leftOnly(yAxisLabel: 'Temperature (°C)'),
          yDivisions: 2,
          irregularity: 0,
        );
        final area = painter.computeLayout(kChartTestSize).chartArea;
        final title = layoutText('Temperature (°C)', style);
        final left = padding.left;
        final right = left + title.height;
        final top = area.center.dy - title.width / 2;
        final bottom = area.center.dy + title.width / 2;
        expect(
          await _inkInRect(
            painter,
            Rect.fromLTRB(left, top + 2, right, bottom - 2),
          ),
          greaterThan(0),
        );
        // Nothing in the title strip above or below the title.
        expect(
          await _inkInRect(painter, Rect.fromLTRB(left, 0, right, top - 1)),
          0,
        );
        expect(
          await _inkInRect(
            painter,
            Rect.fromLTRB(left, bottom + 1, right, kChartTestSize.height),
          ),
          0,
        );
      },
    );
  });

  group('Right Y axis layout', () {
    test('right-axis points map to the right scale, left to the left', () {
      final layout = _painter(_data()).computeLayout(kChartTestSize);
      final area = layout.chartArea;
      final right = layout.points
          .where((p) => p.seriesName == 'Right')
          .toList();
      final left = layout.points.where((p) => p.seriesName == 'Left').toList();
      // 50 of 0–100 is half height; 100 is the top.
      expect(right[0].center.dy, closeTo(area.center.dy, 0.001));
      expect(right[1].center.dy, closeTo(area.top, 0.001));
      // 0 of 0–25 is the bottom; 25 is the top.
      expect(left[0].center.dy, closeTo(area.bottom, 0.001));
      expect(left[1].center.dy, closeTo(area.top, 0.001));
    });

    test('a function series on the right is sampled on the right scale', () {
      const data = LineChartData(
        series: [],
        minX: 0,
        maxX: 10,
        minY: 0,
        maxY: 1,
        rightYAxis: RightYAxis(min: 0, max: 100),
        functionSeries: [
          FunctionSeriesData(
            name: 'f',
            color: _red,
            function: _wave,
            displayXs: [5, 10],
            yAxis: YAxisSide.right,
          ),
        ],
      );
      final layout = _painter(data).computeLayout(kChartTestSize);
      final area = layout.chartArea;
      // f(5) = 50, half height; f(10) = 100, the top.
      expect(layout.points[0].center.dy, closeTo(area.center.dy, 0.001));
      expect(layout.points[1].center.dy, closeTo(area.top, 0.001));
      expect(layout.segments.every((s) => s.yAxis == YAxisSide.right), isTrue);
    });

    test('the band takes the label gap plus the widest tick label', () {
      final without = _chartArea(_data(right: null, rightSide: YAxisSide.left));
      final withAxis = _chartArea(_data());
      // Ticks at 0, 25, 50, 75 and 100: "100" is the widest.
      final widest = layoutText('100', HandDrawnDefaults.chartLabelStyle).width;
      expect(
        without.right - withAxis.right,
        closeTo(chartYLabelGap + widest, 0.001),
      );
      // Only the right edge moves.
      expect(withAxis.left, without.left);
      expect(withAxis.top, without.top);
      expect(withAxis.bottom, without.bottom);
    });

    test('the band grows with longer labels and with a title', () {
      final plain = _chartArea(_data());
      final longLabels = _chartArea(
        _data(
          right: const RightYAxis(
            min: 0,
            max: 100,
            valueFormatter: _millimetres,
          ),
        ),
      );
      final titled = _chartArea(
        _data(right: const RightYAxis(min: 0, max: 100, label: 'Rain')),
      );
      expect(longLabels.right, lessThan(plain.right));
      final title = layoutText('Rain', HandDrawnDefaults.chartLabelStyle);
      expect(
        plain.right - titled.right,
        closeTo(chartYAxisTitleGap + title.height, 0.001),
      );
    });

    test('a reserved right legend sits beyond the axis band', () {
      final painter = _painter(
        _data(right: const RightYAxis(min: 0, max: 100, label: 'Rain')),
        legendConfig: ChartLegendConfig.externalRightBoxed,
      );
      final legend = _paintAndGetLegendArea(painter);
      const style = HandDrawnDefaults.chartLabelStyle;
      // The band: label gap, widest tick ("100"), title gap, title.
      final band =
          chartYLabelGap +
          layoutText('100', style).width +
          chartYAxisTitleGap +
          layoutText('Rain', style).height;
      expect(
        legend.left,
        closeTo(
          painter.chartArea.right +
              band +
              HandDrawnDefaults.chartLegendEntryGap,
          0.001,
        ),
      );
    });

    test('an overlay right legend ends where the axis band begins', () {
      final painter = _painter(
        _data(),
        legendConfig: ChartLegendConfig.externalRightBoxed.copyWith(
          reserveSpace: false,
        ),
      );
      final legend = _paintAndGetLegendArea(painter);
      expect(legend.right, closeTo(painter.chartArea.right, 0.001));
    });

    test('a bottom legend spans the full padded width', () {
      final painter = _painter(_data());
      final legend = _paintAndGetLegendArea(painter);
      expect(legend.left, painter.frame.paddedBounds.left);
      expect(legend.right, painter.frame.paddedBounds.right);
    });

    test('a reserved right legend sits beyond an untitled band', () {
      final painter = _painter(
        _data(),
        legendConfig: ChartLegendConfig.externalRightBoxed,
      );
      final legend = _paintAndGetLegendArea(painter);
      final widest = layoutText('100', HandDrawnDefaults.chartLabelStyle).width;
      expect(
        legend.left,
        closeTo(
          painter.chartArea.right +
              chartYLabelGap +
              widest +
              HandDrawnDefaults.chartLegendEntryGap,
          0.001,
        ),
      );
    });

    test('a right legend never takes more width than the plot keeps', () {
      const size = Size(330, 300);
      final painter = HandDrawnLineChartPainter(
        data: const LineChartData(
          minX: 0,
          maxX: 10,
          minY: 0,
          maxY: 25,
          rightYAxis: RightYAxis(
            min: 0,
            max: 100,
            label: 'Rainfall (mm)',
            valueFormatter: _millimetres,
          ),
          series: [
            LineSeriesData(
              name: 'Average monthly temperature',
              color: _red,
              points: [LinePoint(x: 0, y: 0), LinePoint(x: 10, y: 25)],
            ),
            LineSeriesData(
              name: 'Total monthly rainfall',
              color: _blue,
              yAxis: YAxisSide.right,
              points: [LinePoint(x: 0, y: 50), LinePoint(x: 10, y: 100)],
            ),
          ],
        ),
        legendConfig: ChartLegendConfig.externalRightBoxed,
      );
      painter.paint(Canvas(PictureRecorder()), size);
      final frame = painter.frame;
      expect(
        frame.legendLayout!.size.width,
        lessThanOrEqualTo(frame.legendArea.width + 0.001),
      );
      expect(
        frame.chartArea.width,
        greaterThanOrEqualTo(frame.legendArea.width),
      );
    });

    test(
      'a right axis band wider than the chart fails the layout assertion',
      () {
        final painter = _painter(
          _data(
            right: const RightYAxis(
              min: 0,
              max: 100,
              label: 'Rainfall (mm)',
              valueFormatter: _millimetres,
            ),
          ),
        );
        expect(
          () => painter.paint(Canvas(PictureRecorder()), const Size(150, 300)),
          throwsAssertionError,
        );
      },
    );

    test('the band measures every tick label, not only the ends', () {
      final painter = HandDrawnLineChartPainter(
        data: _data(
          right: const RightYAxis(min: 0, max: 100, valueFormatter: _wideFifty),
        ),
        yDivisions: 2,
      );
      final without = _chartArea(_data(right: null, rightSide: YAxisSide.left));
      final area = painter.computeLayout(kChartTestSize).chartArea;
      final widest = layoutText(
        'fifty units',
        HandDrawnDefaults.chartLabelStyle,
      ).width;
      expect(
        without.right - area.right,
        closeTo(chartYLabelGap + widest, 0.001),
      );
    });

    test('right-axis points use the right scale on a categorical X axis', () {
      const data = LineChartData(
        minX: 0,
        maxX: 2,
        minY: 0,
        maxY: 10,
        xLabels: ['a', 'b', 'c'],
        rightYAxis: RightYAxis(min: 0, max: 100),
        series: [
          LineSeriesData(
            name: 'Right',
            color: _blue,
            yAxis: YAxisSide.right,
            points: [LinePoint(x: 1, y: 50)],
          ),
        ],
      );
      final layout = _painter(data).computeLayout(kChartTestSize);
      expect(
        layout.points.single.center.dx,
        closeTo(layout.chartArea.center.dx, 0.001),
      );
      expect(
        layout.points.single.center.dy,
        closeTo(layout.chartArea.center.dy, 0.001),
      );
    });

    test('rotated X labels leave the right axis band unchanged', () {
      final data = _data(right: const RightYAxis(min: 0, max: 100));
      final flat = _chartArea(data);
      final rotated = HandDrawnLineChartPainter(
        data: data,
        xLabelConfig: ChartLabelConfig.diagonalLeft,
      ).computeLayout(kChartTestSize).chartArea;
      expect(rotated.right, flat.right);
      expect(rotated.bottom, lessThan(flat.bottom));
    });
  });

  // ══════════════════════════════════════════════════════════════════════
  // HIT TESTING
  // ══════════════════════════════════════════════════════════════════════

  group('Right Y axis hit testing', () {
    test('a point hit on a right-axis series reports the right axis', () {
      final layout = _painter(_data()).computeLayout(kChartTestSize);
      final target = layout.points.firstWhere((p) => p.seriesName == 'Right');
      final hit = layout.hitTest(target.center);
      expect(hit, isA<LinePointHit>());
      final point = hit! as LinePointHit;
      expect(point.yAxis, YAxisSide.right);
      expect(point.point.y, 50);
    });

    test('a segment hit interpolates in the right axis units', () {
      final layout = _painter(_data()).computeLayout(kChartTestSize);
      final seg = layout.segments.firstWhere((s) => s.seriesName == 'Right');
      final mid = Offset.lerp(seg.start, seg.end, 0.5)!;
      final hit = layout.hitTest(mid);
      expect(hit, isA<LineSegmentHit>());
      final segment = hit! as LineSegmentHit;
      expect(segment.yAxis, YAxisSide.right);
      expect(segment.interpolatedY, closeTo(75, 0.5));
    });

    test('left-axis hits and layouts report the left axis', () {
      final layout = _painter(_data()).computeLayout(kChartTestSize);
      final target = layout.points.firstWhere((p) => p.seriesName == 'Left');
      expect(target.yAxis, YAxisSide.left);
      expect(layout.hitTest(target.center)!.yAxis, YAxisSide.left);
      expect(
        layout.segments
            .where((s) => s.seriesName == 'Left')
            .every((s) => s.yAxis == YAxisSide.left),
        isTrue,
      );
    });
  });

  // ══════════════════════════════════════════════════════════════════════
  // PAINTING
  // ══════════════════════════════════════════════════════════════════════

  group('Right Y axis painting', () {
    // Series along the bottom only, so the plot's upper area holds just
    // the axes.
    const quiet = LineChartData(
      minX: 0,
      maxX: 10,
      minY: 0,
      maxY: 10,
      rightYAxis: RightYAxis(min: 0, max: 100, label: 'Rain'),
      series: [
        LineSeriesData(
          name: 'Flat',
          color: _red,
          showFill: false,
          points: [LinePoint(x: 0, y: 0), LinePoint(x: 10, y: 0)],
        ),
      ],
    );

    test('draws the axis line along the chart area right edge', () async {
      final painter = _painter(quiet, grid: GridConfig.none);
      final area = painter.computeLayout(kChartTestSize).chartArea;
      final y = area.top + area.height * 0.4;
      final onAxis = Rect.fromLTRB(area.right - 2, y, area.right + 2, y + 10);
      final inside = Rect.fromLTRB(area.right - 20, y, area.right - 6, y + 10);
      expect(await _inkInRect(painter, onAxis), greaterThan(0));
      expect(await _inkInRect(painter, inside), 0);
    });

    test('draws tick labels and the title in the band', () async {
      final withTitle = _painter(quiet, grid: GridConfig.none);
      final withoutTitle = _painter(
        quiet.copyWith(rightYAxis: const RightYAxis(min: 0, max: 100)),
        grid: GridConfig.none,
      );
      Rect band(HandDrawnLineChartPainter p) {
        final area = p.computeLayout(kChartTestSize).chartArea;
        return Rect.fromLTRB(
          area.right + 2,
          area.top - 8,
          kChartTestSize.width,
          area.bottom + 8,
        );
      }

      final titled = await _inkInRect(withTitle, band(withTitle));
      final untitled = await _inkInRect(withoutTitle, band(withoutTitle));
      expect(untitled, greaterThan(0));
      expect(titled, greaterThan(untitled));
    });

    // Fill-test charts: the left range runs -10 to 10, so on a zero-crossing
    // chart the X axis line sits halfway up. The right range runs -10 to 30,
    // so its own zero is a quarter of the way up.
    LineChartData fillData({
      required List<LinePoint> rightPoints,
      double minY = -10,
      bool zeroCrossing = true,
    }) => LineChartData(
      minX: 0,
      maxX: 10,
      minY: minY,
      maxY: 10,
      axisDisplay: zeroCrossing
          ? const AxisDisplay(horizontal: AxisDisplayMode.zeroCrossing)
          : AxisDisplay.edge,
      rightYAxis: const RightYAxis(min: -10, max: 30),
      series: [
        LineSeriesData(
          name: 'Right',
          color: _blue,
          yAxis: YAxisSide.right,
          points: rightPoints,
        ),
      ],
    );

    const flatAt20 = [LinePoint(x: 0, y: 20), LinePoint(x: 10, y: 20)];

    test(
      'a right series fills down to the X axis line at the left zero',
      () async {
        // The line sits three quarters of the way up.
        final painter = _painter(
          fillData(rightPoints: flatAt20),
          grid: GridConfig.none,
        );
        expect(await _inkInRect(painter, _probe(painter, 0.6)), greaterThan(0));
        // Below the axis line, including the right scale's own zero.
        expect(await _inkInRect(painter, _probe(painter, 0.4)), 0);
        expect(await _inkInRect(painter, _probe(painter, 0.25)), 0);
      },
    );

    test('a right series crossing the X axis line fills toward it from both '
        'sides', () async {
      // From a tenth of the way up to nine tenths, crossing the axis line
      // halfway across.
      final painter = _painter(
        fillData(
          rightPoints: const [LinePoint(x: 0, y: -6), LinePoint(x: 10, y: 26)],
        ),
        grid: GridConfig.none,
      );
      Future<int> ink(double fraction, double across) =>
          _inkInRect(painter, _probe(painter, fraction, across: across));
      // A fifth of the way across the line is at 0.26: filled up to 0.5.
      expect(await ink(0.4, 0.2), greaterThan(0));
      expect(await ink(0.15, 0.2), 0);
      expect(await ink(0.6, 0.2), 0);
      // Four fifths across the line is at 0.74: filled down to 0.5.
      expect(await ink(0.6, 0.8), greaterThan(0));
      expect(await ink(0.85, 0.8), 0);
      expect(await ink(0.4, 0.8), 0);
    });

    test('a right series fills to the bottom edge when the X axis line is '
        'there', () async {
      // Zero-crossing, but the left range (0–10) keeps zero out, so the
      // X axis line stays at the bottom edge.
      final zeroOutOfRange = _painter(
        fillData(rightPoints: flatAt20, minY: 0),
        grid: GridConfig.none,
      );
      expect(
        await _inkInRect(zeroOutOfRange, _probe(zeroOutOfRange, 0.1)),
        greaterThan(0),
      );
      // An edge-aligned X axis.
      final edge = _painter(
        fillData(rightPoints: flatAt20, zeroCrossing: false),
        grid: GridConfig.none,
      );
      expect(await _inkInRect(edge, _probe(edge, 0.1)), greaterThan(0));
    });

    test('a right function series fills to the X axis line', () async {
      final painter = _painter(
        const LineChartData(
          series: [],
          minX: 0,
          maxX: 10,
          minY: -10,
          maxY: 10,
          axisDisplay: AxisDisplay(horizontal: AxisDisplayMode.zeroCrossing),
          rightYAxis: RightYAxis(min: -10, max: 30),
          functionSeries: [
            FunctionSeriesData(
              name: 'Twenty',
              color: _blue,
              function: _twenty,
              yAxis: YAxisSide.right,
            ),
          ],
        ),
        grid: GridConfig.none,
      );
      expect(await _inkInRect(painter, _probe(painter, 0.6)), greaterThan(0));
      expect(await _inkInRect(painter, _probe(painter, 0.4)), 0);
    });

    test(
      'the title sits outside the tick labels and reads top to bottom',
      () async {
        // In the test font a letter is a solid box and a space is blank, so
        // "X XX" read top to bottom is one box, a gap, then two boxes.
        final data = _data(
          right: const RightYAxis(min: 0, max: 100, label: 'X XX'),
        );
        final painter = _painter(data, grid: GridConfig.none);
        final area = painter.computeLayout(kChartTestSize).chartArea;
        const style = HandDrawnDefaults.chartLabelStyle;
        final titleLeft =
            area.right + chartYLabelGap + layoutText('100', style).width;
        final w = kChartTestSize.width.toInt();
        final pixels = await rasterize(
          (canvas) => painter.paint(canvas, kChartTestSize),
          w,
          kChartTestSize.height.toInt(),
        );
        final inkRows = <int>[];
        for (int y = 0; y < kChartTestSize.height; y++) {
          for (int x = titleLeft.ceil() + 1; x < w; x++) {
            if (alphaAt(pixels, w, x, y) > 0) {
              inkRows.add(y);
              break;
            }
          }
        }
        expect(inkRows, isNotEmpty);
        // Runs of consecutive inked rows, top to bottom.
        final runs = <int>[1];
        for (int i = 1; i < inkRows.length; i++) {
          if (inkRows[i] == inkRows[i - 1] + 1) {
            runs[runs.length - 1]++;
          } else {
            runs.add(1);
          }
        }
        expect(runs, hasLength(2));
        expect(runs[1], greaterThan(runs[0]));
        // Centered on the chart area's height.
        final mid = (inkRows.first + inkRows.last) / 2;
        expect(mid, closeTo(area.center.dy, 2));
      },
    );

    test('clipToChartArea leaves the right axis labels visible', () async {
      final painter = _painter(
        quiet,
        grid: GridConfig.none,
        clipToChartArea: true,
      );
      final area = painter.computeLayout(kChartTestSize).chartArea;
      final band = Rect.fromLTRB(
        area.right + 2,
        area.top - 8,
        kChartTestSize.width,
        area.bottom + 8,
      );
      expect(await _inkInRect(painter, band), greaterThan(0));
    });

    test('shouldRepaint follows rightYAxis', () {
      final a = _painter(_data());
      expect(a.shouldRepaint(_painter(_data())), isFalse);
      expect(
        a.shouldRepaint(
          _painter(_data(right: const RightYAxis(min: 0, max: 200))),
        ),
        isTrue,
      );
    });

    testWidgets('HandDrawnLineChart renders a chart with a right axis', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          HandDrawnLineChart(
            data: _data(
              right: const RightYAxis(
                min: 0,
                max: 100,
                label: 'Rainfall (mm)',
                valueFormatter: _mm,
              ),
            ),
            legendConfig: ChartLegendConfig.externalRightBoxed,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is HandDrawnLineChartPainter,
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'HandDrawnLineChart checks the right axis once its data is not empty',
      (tester) async {
        LineChartData invalidRightAxis(List<LinePoint> points) => LineChartData(
          minX: 0,
          maxX: 10,
          minY: 0,
          maxY: 10,
          rightYAxis: const RightYAxis(min: 10, max: 0),
          series: [
            LineSeriesData(
              name: 'Right',
              color: _blue,
              yAxis: YAxisSide.right,
              points: points,
            ),
          ],
        );

        await tester.pumpWidget(
          testApp(HandDrawnLineChart(data: invalidRightAxis(const []))),
        );
        expect(tester.takeException(), isNull);
        expect(find.text('No data for this range'), findsOneWidget);

        await tester.pumpWidget(
          testApp(
            HandDrawnLineChart(
              data: invalidRightAxis(const [LinePoint(x: 5, y: 5)]),
            ),
          ),
        );
        expect(tester.takeException(), isA<ArgumentError>());
      },
    );
  });
}
