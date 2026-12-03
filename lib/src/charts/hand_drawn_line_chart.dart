import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../hand_drawn_constants.dart';
import '../hand_drawn_toolkit_defaults.dart';
import 'chart_data.dart';
import 'chart_interaction.dart';
import 'chart_layout.dart'
    show ChartFrameLayout, YAxisText, checkAxisRange, defaultNumericFormatter;
import 'chart_widget_helpers.dart';
import 'hand_drawn_chart_painter.dart';
import 'line_series_resolver.dart';

/// Painter for hand-drawn line charts.
///
/// Points are positioned using [LinePoint.x] within the `minX`–`maxX` range.
/// Supports both numeric and categorical X-axis modes.
///
/// Legend entries follow [ChartLegendEntries.fromLineChartData] — when
/// the data contains multiple series (point + function combined),
/// entries are auto-generated from each series' name and color. With
/// one or zero series the chart renders no legend by default. The
/// helper is the single source of truth, so a standalone
/// [HandDrawnLegend] fed the same data renders the exact same
/// entries.
///
/// With [LineChartData.rightYAxis] set, the painter also draws a second
/// Y axis along the right edge, reserves a band for its labels, and
/// measures, paints and hit-tests each series on its own axis (see
/// [RightYAxis]).
class HandDrawnLineChartPainter extends HandDrawnChartPainter {
  HandDrawnLineChartPainter({
    required this.data,
    super.clipToChartArea,
    super.seed,
    super.axisColor,
    super.grid,
    TextStyle? labelStyle,
    super.irregularity,
    super.segments,
    super.yDivisions,
    super.xDivisions,
    super.padding,
    super.titleStyle,
    super.legendStyle,
    super.axisStrokeWidth,
    super.xLabelConfig,
    super.legendConfig,
  }) : super(
         xLabels: data.xLabels,
         legend: ChartLegendEntries.fromLineChartData(data),
         yMin: data.minY,
         yMax: data.maxY,
         xMin: data.minX,
         xMax: data.maxX,
         yAxisLabel: data.yAxisLabel,
         xAxisLabel: data.xAxisLabel,
         title: data.title,
         labelStyle: labelStyle ?? HandDrawnDefaults.chartLabelStyle,
         yValueFormatter: data.yValueFormatter,
         xValueFormatter: data.xValueFormatter,
         axisDisplay: data.axisDisplay,
       ) {
    for (int s = 0; s < data.series.length; s++) {
      final series = data.series[s];
      for (int i = 0; i < series.points.length; i++) {
        final p = series.points[i];
        if (!p.x.isFinite || !p.y.isFinite) {
          throw ArgumentError(
            'LinePoint coordinates must be finite, got (${p.x}, ${p.y}) at '
            'series "${series.name}" index $i.',
          );
        }
      }
    }
    _checkRightAxis(data);
  }

  final LineChartData data;

  // ── Right Y axis ───────────────────────────────────────────────────────

  static void _checkRightAxis(LineChartData data) {
    final right = data.rightYAxis;
    if (right != null) {
      checkAxisRange(
        right.min,
        right.max,
        minName: 'rightYAxis.min',
        maxName: 'rightYAxis.max',
      );
      return;
    }
    final onRight = [
      for (final s in data.series)
        if (s.yAxis == YAxisSide.right) s.name,
      for (final f in data.functionSeries)
        if (f.yAxis == YAxisSide.right) f.name,
    ];
    if (onRight.isNotEmpty) {
      throw ArgumentError(
        'Series on YAxisSide.right need LineChartData.rightYAxis, which is '
        'null: ${onRight.map((name) => '"$name"').join(', ')}.',
      );
    }
  }

  /// The right axis's tick labels, formatted with
  /// [RightYAxis.valueFormatter], and its title ([RightYAxis.label]), laid
  /// out once. Null without [LineChartData.rightYAxis].
  @override
  late final YAxisText? rightAxisText = switch (data.rightYAxis) {
    null => null,
    final right => YAxisText.layout(
      min: right.min,
      max: right.max,
      divisions: yDivisions,
      format: right.valueFormatter ?? defaultNumericFormatter,
      title: right.label,
      style: labelStyle,
    ),
  };

  /// Maps a Y value on [side] to a canvas Y within [frame]'s chart area.
  /// The constructor guarantees [LineChartData.rightYAxis] is set whenever
  /// a series is on [YAxisSide.right].
  double _yOn(ChartFrameLayout frame, YAxisSide side, double value) =>
      switch (side) {
        YAxisSide.left => frame.yToCanvas(value),
        YAxisSide.right => frame.scaleToCanvasY(
          value,
          min: data.rightYAxis!.min,
          max: data.rightYAxis!.max,
        ),
      };

  /// Computes an immutable layout snapshot for this line chart at [size].
  ///
  /// The returned [LineChartLayout] contains point and segment layouts
  /// across all series, using logical (non-wobbly) geometry. Hit-test
  /// results are based on these logical positions, ensuring wobble does
  /// not affect interaction behavior.
  ///
  /// Valid only for the given [size]. Recompute when size changes.
  LineChartLayout computeLayout(Size size) {
    final frame = buildFrame(size);

    final allPoints = <LinePointLayout>[];
    final allSegments = <LineSegmentLayout>[];

    final resolved = resolveLineSeries(data);

    for (int s = 0; s < resolved.length; s++) {
      final series = resolved[s];

      // Point layout from sparse displayPoints (index into displayPoints).
      for (int i = 0; i < series.displayPoints.length; i++) {
        final pt = series.displayPoints[i];
        final center = Offset(
          frame.xToCanvasValue(pt.x),
          _yOn(frame, series.yAxis, pt.y),
        );
        allPoints.add(
          LinePointLayout(
            seriesIndex: s,
            seriesName: series.name,
            pointIndex: i,
            rawPoint: pt,
            center: center,
            yAxis: series.yAxis,
          ),
        );
      }

      // Segment layout from every pathRun. segmentIndex is flat across
      // runs within a series; discontinuities appear as gaps in the
      // segment stream rather than as bridging segments.
      int segIdx = 0;
      for (final run in series.pathRuns) {
        if (run.length < 2) continue;
        final canvas = [
          for (final p in run)
            Offset(frame.xToCanvasValue(p.x), _yOn(frame, series.yAxis, p.y)),
        ];
        for (int i = 0; i < run.length - 1; i++) {
          allSegments.add(
            LineSegmentLayout(
              seriesIndex: s,
              seriesName: series.name,
              segmentIndex: segIdx++,
              rawStartPoint: run[i],
              rawEndPoint: run[i + 1],
              start: canvas[i],
              end: canvas[i + 1],
              yAxis: series.yAxis,
            ),
          );
        }
      }
    }

    return LineChartLayout(
      size: size,
      chartArea: frame.chartArea,
      points: allPoints,
      segments: allSegments,
    );
  }

  /// Paints each series' line and, where the series shows a fill, a
  /// semi-transparent fill between the line and the drawn X axis line.
  ///
  /// The X axis line is the chart area's bottom edge or, when the chart has
  /// a zero-crossing horizontal axis
  /// (`data.axisDisplay.horizontal == AxisDisplayMode.zeroCrossing`) and
  /// zero is inside the visible Y range, the zero line. Fill above the axis
  /// line runs down to it and fill below runs up to it.
  ///
  /// Each series is drawn on its own axis ([LineSeriesData.yAxis]), and
  /// every series fills to the same drawn axis line, whichever axis it is
  /// on.
  @override
  void paintData(Canvas canvas, Size size) {
    final fillBaselineY = frame.resolvedHorizontalAxisY(
      zeroCrossing: data.axisDisplay.horizontal == AxisDisplayMode.zeroCrossing,
    );

    final resolved = resolveLineSeries(data);

    for (int s = 0; s < resolved.length; s++) {
      final series = resolved[s];
      double toY(double v) => _yOn(frame, series.yAxis, v);

      // Per-run rendering: each pathRun becomes an independent fill +
      // stroke. Ordinary series always have a single run; function series
      // may have multiple when the function has discontinuities.
      for (int r = 0; r < series.pathRuns.length; r++) {
        final run = series.pathRuns[r];
        if (run.isEmpty) continue;

        final points = [
          for (final p in run) Offset(xToCanvasValue(p.x), toY(p.y)),
        ];

        if (series.showFill && points.length >= 2) {
          final fillPath = Path();
          _appendFillToBaseline(fillPath, points, fillBaselineY);
          canvas.drawPath(
            fillPath,
            Paint()
              ..color = series.color.withValues(alpha: lineFillAlpha)
              ..style = PaintingStyle.fill,
          );
        }

        final linePaint = Paint()
          ..color = series.color
          ..strokeWidth = lineStrokeWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;

        if (series.renderMode == ResolvedLineRenderMode.segmentedStroke) {
          for (int i = 0; i < points.length - 1; i++) {
            final lineSeed =
                seed +
                lineChartSeedOffset +
                s * lineSeriesSeedMultiplier +
                i * linePointSeedStep;
            canvas.drawPath(
              wobblyLine(
                points[i],
                points[i + 1],
                lineSeed,
                segmentCount: lineSegmentCount,
              ),
              linePaint,
            );
          }
        } else if (points.length >= 2) {
          // Anchor-stride wobble: walk the sampled polyline in fixed
          // strides, treating every Nth sample as a pinned anchor and
          // wobbling the samples in between. Each anchor segment shares
          // its endpoint with the next, so the line stays continuous,
          // but each segment's wobble phase is independent (per-segment
          // seed) and amplitude is auto-capped to the segment's length.
          final stride = series.wobbleAnchorStride;
          for (int i = 0; i < points.length - 1; i += stride) {
            final endIdx = math.min(i + stride, points.length - 1);
            final sub = points.sublist(i, endIdx + 1);
            final anchorSeed =
                seed +
                lineChartSeedOffset +
                s * lineSeriesSeedMultiplier +
                r * lineRunSeedMultiplier +
                i * linePointSeedStep;
            canvas.drawPath(wobblePolyline(sub, anchorSeed), linePaint);
          }
        }
      }

      final dotPaint = Paint()
        ..color = series.color
        ..style = PaintingStyle.fill;
      for (int i = 0; i < series.displayPoints.length; i++) {
        final pt = series.displayPoints[i];
        final center = Offset(xToCanvasValue(pt.x), toY(pt.y));
        final dotSeed =
            seed +
            lineDotSeedOffset +
            s * lineSeriesSeedMultiplier +
            i * linePointSeedStep;
        canvas.drawPath(
          wobblyCircle(
            center,
            lineDotRadius,
            dotSeed,
            jitter: irregularity * lineDotJitterRatio,
            points: lineDotCirclePoints,
          ),
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandDrawnLineChartPainter oldDelegate) {
    return oldDelegate.data != data || super.shouldRepaint(oldDelegate);
  }
}

/// Widget wrapper for the hand-drawn line chart.
class HandDrawnLineChart extends StatelessWidget {
  const HandDrawnLineChart({
    required this.data,
    this.height = HandDrawnDefaults.chartHeight,
    this.seed = HandDrawnDefaults.seed,
    this.axisColor = HandDrawnDefaults.chartAxisColor,
    this.grid = GridConfig.standard,
    this.labelStyle,
    this.irregularity = HandDrawnDefaults.chartIrregularity,
    this.segments = HandDrawnDefaults.chartSegments,
    this.yDivisions = HandDrawnDefaults.chartYDivisions,
    this.xDivisions = HandDrawnDefaults.chartXDivisions,
    this.padding = HandDrawnDefaults.chartPadding,
    this.titleStyle,
    this.legendStyle,
    this.axisStrokeWidth = HandDrawnDefaults.chartAxisStrokeWidth,
    this.emptyStyle,
    this.emptyMessage = 'No data for this range',
    this.clipToChartArea = false,
    this.xLabelConfig = ChartLabelConfig.horizontal,
    this.legendConfig = ChartLegendConfig.inlineBottom,
    super.key,
  });

  final LineChartData? data;
  final double height;
  final int seed;
  final Color axisColor;

  /// Grid configuration bundle. See [GridConfig] for all knobs.
  final GridConfig grid;
  final TextStyle? labelStyle;
  final double irregularity;
  final int segments;
  final int yDivisions;
  final int xDivisions;
  final EdgeInsets padding;
  final TextStyle? titleStyle;
  final TextStyle? legendStyle;
  final double axisStrokeWidth;
  final TextStyle? emptyStyle;

  /// Message shown when [data] is non-null but empty.
  final String emptyMessage;

  /// When `true`, data rendering is clipped to the chart's plot area so
  /// values outside their axis's range can't paint outside the chart. See
  /// [HandDrawnLineChartPainter.clipToChartArea] for details.
  final bool clipToChartArea;

  /// X-axis tick label configuration (rotation, thinning sensitivity).
  /// Defaults to horizontal labels. See [ChartLabelConfig] for usage
  /// and named presets.
  final ChartLabelConfig xLabelConfig;

  /// Legend layout configuration. Defaults to
  /// [ChartLegendConfig.inlineBottom] — a single inline row at the
  /// bottom of the chart, no box, hard-truncates on overflow. See
  /// [ChartLegendConfig] for external boxed presets and the
  /// standalone-widget composition pattern.
  final ChartLegendConfig legendConfig;

  /// Returns a copy of this widget with the given fields replaced.
  /// Fields not specified retain their current value. Nullable fields
  /// cannot be cleared via [copyWith] — construct a new
  /// [HandDrawnLineChart] directly when that's needed. Follows the same
  /// convention as [LineChartData.copyWith].
  HandDrawnLineChart copyWith({
    LineChartData? data,
    double? height,
    int? seed,
    Color? axisColor,
    GridConfig? grid,
    TextStyle? labelStyle,
    double? irregularity,
    int? segments,
    int? yDivisions,
    int? xDivisions,
    EdgeInsets? padding,
    TextStyle? titleStyle,
    TextStyle? legendStyle,
    double? axisStrokeWidth,
    TextStyle? emptyStyle,
    String? emptyMessage,
    bool? clipToChartArea,
    ChartLabelConfig? xLabelConfig,
    ChartLegendConfig? legendConfig,
    Key? key,
  }) {
    return HandDrawnLineChart(
      data: data ?? this.data,
      height: height ?? this.height,
      seed: seed ?? this.seed,
      axisColor: axisColor ?? this.axisColor,
      grid: grid ?? this.grid,
      labelStyle: labelStyle ?? this.labelStyle,
      irregularity: irregularity ?? this.irregularity,
      segments: segments ?? this.segments,
      yDivisions: yDivisions ?? this.yDivisions,
      xDivisions: xDivisions ?? this.xDivisions,
      padding: padding ?? this.padding,
      titleStyle: titleStyle ?? this.titleStyle,
      legendStyle: legendStyle ?? this.legendStyle,
      axisStrokeWidth: axisStrokeWidth ?? this.axisStrokeWidth,
      emptyStyle: emptyStyle ?? this.emptyStyle,
      emptyMessage: emptyMessage ?? this.emptyMessage,
      clipToChartArea: clipToChartArea ?? this.clipToChartArea,
      xLabelConfig: xLabelConfig ?? this.xLabelConfig,
      legendConfig: legendConfig ?? this.legendConfig,
      key: key ?? this.key,
    );
  }

  @override
  Widget build(BuildContext context) {
    return buildChartBody(
      isLoading: data == null,
      isEmpty: data?.isEmpty ?? true,
      height: height,
      emptyStyle: emptyStyle,
      emptyMessage: emptyMessage,
      builder: () => CustomPaint(
        size: Size.infinite,
        painter: HandDrawnLineChartPainter(
          data: data!,
          seed: seed,
          axisColor: axisColor,
          grid: grid,
          labelStyle: labelStyle,
          irregularity: irregularity,
          segments: segments,
          yDivisions: yDivisions,
          xDivisions: xDivisions,
          padding: padding,
          titleStyle: titleStyle,
          legendStyle: legendStyle,
          axisStrokeWidth: axisStrokeWidth,
          clipToChartArea: clipToChartArea,
          xLabelConfig: xLabelConfig,
          legendConfig: legendConfig,
        ),
      ),
    );
  }
}

// Appends to [fillPath] the region between the polyline [points] and the
// horizontal line at canvas Y [baselineY]: one closed sub-path per region,
// a stretch of points on one side of the line, so each region fills
// toward the line from its own side.
//
//   * A point exactly on the line closes the region before it and opens
//     the region after it.
//   * A segment strictly crossing the line gets the crossing point,
//     interpolated along the segment, as the closing vertex of one region
//     and the opening vertex of the next.
void _appendFillToBaseline(
  Path fillPath,
  List<Offset> points,
  double baselineY,
) {
  // +1 above the line, -1 below it and 0 on it (canvas Y grows downward).
  int sideOf(Offset p) => p.dy == baselineY ? 0 : (p.dy < baselineY ? 1 : -1);

  final region = <Offset>[points.first];

  void closeRegion() {
    if (region.length >= 2) {
      fillPath.moveTo(region.first.dx, baselineY);
      for (final p in region) {
        fillPath.lineTo(p.dx, p.dy);
      }
      fillPath.lineTo(region.last.dx, baselineY);
      fillPath.close();
    }
    region.clear();
  }

  for (int i = 1; i < points.length; i++) {
    final previous = points[i - 1];
    final point = points[i];
    final previousSide = sideOf(previous);
    final side = sideOf(point);

    if (previousSide * side < 0) {
      // The segment crosses the line: end this region at the crossing
      // and start the next one there.
      final t = (previous.dy - baselineY) / (previous.dy - point.dy);
      final crossing = Offset(
        previous.dx + (point.dx - previous.dx) * t,
        baselineY,
      );
      region.add(crossing);
      closeRegion();
      region
        ..add(crossing)
        ..add(point);
    } else if (previousSide == 0 && side != 0) {
      // Leaving the line: the previous point opens the next region.
      closeRegion();
      region
        ..add(previous)
        ..add(point);
    } else if (side == 0 && previousSide != 0) {
      // Arriving on the line: the point closes this region and opens the
      // next.
      region.add(point);
      closeRegion();
      region.add(point);
    } else {
      region.add(point);
    }
  }

  closeRegion();
}
