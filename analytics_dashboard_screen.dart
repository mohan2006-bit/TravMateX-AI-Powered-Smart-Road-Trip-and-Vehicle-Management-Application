import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'analytics_model.dart';
import 'analytics_service.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState
    extends State<AnalyticsDashboardScreen> {
  final AnalyticsService _analyticsService = AnalyticsService();

  bool _isLoading = true;
  String? _errorMessage;

  AnalyticsModel _analytics = AnalyticsModel.empty();

  int _selectedPieSection = -1;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _analyticsService.getAnalytics();

      if (!mounted) return;

      setState(() {
        _analytics = result;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  String _formatNumber(
      double value, {
        int decimals = 1,
      }) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(decimals);
  }

  String _formatCompactNumber(double value) {
    final absoluteValue = value.abs();

    if (absoluteValue >= 10000000) {
      return '${(value / 10000000).toStringAsFixed(1)}Cr';
    }

    if (absoluteValue >= 100000) {
      return '${(value / 100000).toStringAsFixed(1)}L';
    }

    if (absoluteValue >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }

    return _formatNumber(value);
  }

  String _formatCurrency(
      double value, {
        int decimals = 0,
      }) {
    return '₹${value.toStringAsFixed(decimals)}';
  }

  double _safeMaximum(
      Iterable<double> values, {
        double minimum = 10,
      }) {
    if (values.isEmpty) {
      return minimum;
    }

    final maximum = values.reduce(math.max);

    if (maximum <= 0) {
      return minimum;
    }

    return maximum * 1.25;
  }

  double _gridInterval(double maximum) {
    if (maximum <= 10) {
      return 2;
    }

    if (maximum <= 50) {
      return 10;
    }

    if (maximum <= 100) {
      return 20;
    }

    if (maximum <= 500) {
      return 100;
    }

    if (maximum <= 1000) {
      return 200;
    }

    return maximum / 5;
  }

  Color _chartColour(int index) {
    final colourScheme = Theme.of(context).colorScheme;

    final colours = <Color>[
      colourScheme.primary,
      colourScheme.secondary,
      colourScheme.tertiary,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.teal,
      Colors.red,
      Colors.indigo,
      Colors.blueGrey,
    ];

    return colours[index % colours.length];
  }

  Widget _buildHeroCard() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colourScheme.primary,
            colourScheme.secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colourScheme.primary.withValues(
              alpha: 0.24,
            ),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Travel Analytics',
                      style:
                      textTheme.headlineSmall?.copyWith(
                        color: colourScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Understand your trips, fuel usage and '
                          'travel expenses with real data.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colourScheme.onPrimary
                            .withValues(alpha: 0.85),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: colourScheme.onPrimary.withValues(
                    alpha: 0.15,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.insights_rounded,
                  size: 42,
                  color: colourScheme.onPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _heroStatistic(
                  icon: Icons.route_rounded,
                  value: _analytics.totalTrips.toString(),
                  label: 'Trips',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStatistic(
                  icon: Icons.map_outlined,
                  value:
                  '${_formatCompactNumber(_analytics.totalDistance)} km',
                  label: 'Distance',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStatistic(
                  icon:
                  Icons.account_balance_wallet_outlined,
                  value: _formatCompactCurrency(
                    _analytics.totalFuelCost,
                  ),
                  label: 'Fuel Cost',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCompactCurrency(double value) {
    return '₹${_formatCompactNumber(value)}';
  }

  Widget _heroStatistic({
    required IconData icon,
    required String value,
    required String label,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 91,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colourScheme.onPrimary.withValues(
          alpha: 0.13,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: colourScheme.onPrimary,
            size: 21,
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.titleSmall?.copyWith(
                color: colourScheme.onPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colourScheme.onPrimary.withValues(
                alpha: 0.75,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colourScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colourScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colourScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = constraints.maxWidth >= 650;
        final cardWidth = wideLayout
            ? (constraints.maxWidth - 24) / 3
            : (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon: Icons.receipt_long_rounded,
                title: 'Fuel Logs',
                value: _analytics.totalFuelLogs.toString(),
                accent: Colors.blue,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon: Icons.water_drop_outlined,
                title: 'Fuel Quantity',
                value: _formatNumber(
                  _analytics.totalFuelUsed,
                  decimals: 2,
                ),
                subtitle: 'Mixed fuel units',
                accent: Colors.green,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon: Icons.speed_rounded,
                title: 'Average Mileage',
                value:
                '${_formatNumber(_analytics.averageMileage, decimals: 2)} km/unit',
                accent: Colors.teal,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon:
                Icons.account_balance_wallet_rounded,
                title: 'Trip Expense',
                value: _formatCurrency(
                  _analytics.totalExpense,
                ),
                accent: Colors.orange,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon: Icons.calculate_rounded,
                title: 'Cost Per KM',
                value: _formatCurrency(
                  _analytics.costPerKm,
                  decimals: 2,
                ),
                accent: Colors.purple,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _summaryCard(
                icon: Icons.local_gas_station_rounded,
                title: 'Fuel Cost',
                value: _formatCurrency(
                  _analytics.totalFuelCost,
                ),
                accent: Colors.red,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
    String? subtitle,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 136,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 23,
            ),
          ),
          const SizedBox(height: 13),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colourScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: colourScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _chartContainer({
    required Widget child,
    String? message,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        16,
        20,
        16,
        16,
      ),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          child,
          if (message != null) ...[
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colourScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMonthlyFuelCostChart() {
    final data = _analytics.monthlyData;
    final colourScheme = Theme.of(context).colorScheme;

    if (data.isEmpty) {
      return _emptyChart(
        icon: Icons.show_chart_rounded,
        title: 'No monthly fuel data',
        message:
        'Add fuel logs to see your monthly fuel-cost trend.',
      );
    }

    final maximum = _safeMaximum(
      data.map((item) => item.fuelCost),
      minimum: 100,
    );

    final spots = <FlSpot>[
      for (int index = 0; index < data.length; index++)
        FlSpot(
          index.toDouble(),
          data[index].fuelCost,
        ),
    ];

    return _chartContainer(
      message:
      'Monthly fuel spending based on your saved fuel logs.',
      child: SizedBox(
        height: 270,
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: math.max(
              1,
              data.length - 1,
            ).toDouble(),
            minY: 0,
            maxY: maximum,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: _gridInterval(maximum),
              getDrawingHorizontalLine: (_) {
                return FlLine(
                  color: colourScheme.outlineVariant
                      .withValues(alpha: 0.7),
                  strokeWidth: 1,
                );
              },
            ),
            borderData: FlBorderData(
              show: false,
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(
                  showTitles: false,
                ),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(
                  showTitles: false,
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 50,
                  interval: _gridInterval(maximum),
                  getTitlesWidget: (value, meta) {
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        '₹${_formatCompactNumber(value)}',
                        style: TextStyle(
                          fontSize: 10,
                          color:
                          colourScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 38,
                  interval: 1,
                  getTitlesWidget: (value, meta) {
                    final index = value.round();

                    if (index < 0 || index >= data.length) {
                      return const SizedBox.shrink();
                    }

                    return SideTitleWidget(
                      meta: meta,
                      space: 10,
                      child: Text(
                        data[index].monthLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color:
                          colourScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(
                getTooltipItems: (spots) {
                  return spots.map((spot) {
                    final index = spot.x.round();
                    final item = data[index];

                    return LineTooltipItem(
                      '${item.fullLabel}\n'
                          '${_formatCurrency(item.fuelCost, decimals: 2)}',
                      TextStyle(
                        color: colourScheme.onInverseSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    );
                  }).toList();
                },
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: data.length > 2,
                preventCurveOverShooting: true,
                color: colourScheme.primary,
                barWidth: 4,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (
                      spot,
                      percent,
                      barData,
                      index,
                      ) {
                    return FlDotCirclePainter(
                      radius: 4,
                      color: colourScheme.primary,
                      strokeWidth: 2,
                      strokeColor:
                      colourScheme.surfaceContainer,
                    );
                  },
                ),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colourScheme.primary.withValues(
                        alpha: 0.28,
                      ),
                      colourScheme.primary.withValues(
                        alpha: 0.02,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  Widget _buildMonthlyDistanceChart() {
    final data = _analytics.monthlyData;
    final colourScheme = Theme.of(context).colorScheme;

    if (data.isEmpty) {
      return _emptyChart(
        icon: Icons.bar_chart_rounded,
        title: 'No monthly distance data',
        message:
        'Create trips to see your monthly distance chart.',
      );
    }

    final maximum = _safeMaximum(
      data.map((item) => item.distance),
      minimum: 100,
    );

    final barGroups = <BarChartGroupData>[
      for (int index = 0; index < data.length; index++)
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: data[index].distance,
              width: data.length > 7 ? 14 : 20,
              color: colourScheme.secondary,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(7),
              ),
            ),
          ],
        ),
    ];

    return _chartContainer(
      message:
      'Distance travelled each month based on saved trips.',
      child: SizedBox(
        height: 270,
        child: BarChart(
          BarChartData(
            minY: 0,
            maxY: maximum,
            alignment: BarChartAlignment.spaceAround,
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: _gridInterval(maximum),
              getDrawingHorizontalLine: (_) {
                return FlLine(
                  color: colourScheme.outlineVariant
                      .withValues(alpha: 0.7),
                  strokeWidth: 1,
                );
              },
            ),
            borderData: FlBorderData(
              show: false,
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(
                  showTitles: false,
                ),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(
                  showTitles: false,
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 45,
                  interval: _gridInterval(maximum),
                  getTitlesWidget: (value, meta) {
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        _formatCompactNumber(value),
                        style: TextStyle(
                          fontSize: 10,
                          color:
                          colourScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 38,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();

                    if (index < 0 || index >= data.length) {
                      return const SizedBox.shrink();
                    }

                    return SideTitleWidget(
                      meta: meta,
                      space: 10,
                      child: Text(
                        data[index].monthLabel,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color:
                          colourScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (
                    group,
                    groupIndex,
                    rod,
                    rodIndex,
                    ) {
                  final item = data[group.x];

                  return BarTooltipItem(
                    '${item.fullLabel}\n'
                        '${_formatNumber(item.distance)} km',
                    TextStyle(
                      color: colourScheme.onInverseSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  );
                },
              ),
            ),
            barGroups: barGroups,
          ),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
  }

  Widget _buildFuelTypeChart() {
    final data = _analytics.fuelTypeDistribution;

    if (data.isEmpty) {
      return _emptyChart(
        icon: Icons.pie_chart_outline_rounded,
        title: 'No fuel-type data',
        message:
        'Add fuel logs to see the fuel-type distribution.',
      );
    }

    final total = data.fold<double>(
      0,
          (sum, item) => sum + item.value,
    );

    return _chartContainer(
      message:
      'Distribution is based on the recorded fuel quantity.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 450;

          final chart = SizedBox(
            width: compact ? 220 : 250,
            height: compact ? 220 : 250,
            child: PieChart(
              PieChartData(
                centerSpaceRadius: compact ? 48 : 58,
                sectionsSpace: 4,
                pieTouchData: PieTouchData(
                  enabled: true,
                  touchCallback: (event, response) {
                    final touchedIndex = response
                        ?.touchedSection
                        ?.touchedSectionIndex;

                    setState(() {
                      _selectedPieSection =
                          touchedIndex ?? -1;
                    });
                  },
                ),
                sections: [
                  for (int index = 0;
                  index < data.length;
                  index++)
                    PieChartSectionData(
                      value: data[index].value,
                      color: _chartColour(index),
                      radius: _selectedPieSection == index
                          ? 72
                          : 62,
                      title: total > 0
                          ? '${((data[index].value / total) * 100).toStringAsFixed(0)}%'
                          : '0%',
                      titleStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                ],
              ),
              duration: const Duration(
                milliseconds: 500,
              ),
              curve: Curves.easeOutCubic,
            ),
          );

          final legend = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int index = 0;
              index < data.length;
              index++) ...[
                _legendItem(
                  colour: _chartColour(index),
                  label: data[index].name,
                  value: _formatNumber(
                    data[index].value,
                    decimals: 2,
                  ),
                ),
                if (index < data.length - 1)
                  const SizedBox(height: 12),
              ],
            ],
          );

          if (compact) {
            return Column(
              children: [
                chart,
                const SizedBox(height: 20),
                legend,
              ],
            );
          }

          return Row(
            children: [
              chart,
              const SizedBox(width: 24),
              Expanded(child: legend),
            ],
          );
        },
      ),
    );
  }

  Widget _legendItem({
    required Color colour,
    required String label,
    required String value,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 13,
          height: 13,
          decoration: BoxDecoration(
            color: colour,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          value,
          style: textTheme.bodySmall?.copyWith(
            color: colourScheme.onSurfaceVariant,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildFuelStationUsage() {
    final data = _analytics.fuelStationUsage.take(6).toList();

    if (data.isEmpty) {
      return _emptyChart(
        icon: Icons.local_gas_station_outlined,
        title: 'No fuel-station data',
        message:
        'Fuel station and brand usage will appear here.',
      );
    }

    final maximum = _safeMaximum(
      data.map((item) => item.value),
      minimum: 1,
    );

    return _chartContainer(
      message:
      'Fuel brand logos will be added during final UI polishing.',
      child: Column(
        children: [
          for (int index = 0;
          index < data.length;
          index++) ...[
            _progressUsageRow(
              icon: Icons.local_gas_station_rounded,
              title: data[index].name,
              value:
              '${_formatNumber(data[index].value)} visits',
              progress: maximum > 0
                  ? data[index].value / maximum
                  : 0,
              colour: _chartColour(index),
            ),
            if (index < data.length - 1)
              const SizedBox(height: 17),
          ],
        ],
      ),
    );
  }

  Widget _progressUsageRow({
    required IconData icon,
    required String title,
    required String value,
    required double progress,
    required Color colour,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 45,
          height: 45,
          decoration: BoxDecoration(
            color: colour.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colour,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: textTheme.bodySmall?.copyWith(
                      color:
                      colourScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress.clamp(0, 1),
                  minHeight: 8,
                  backgroundColor:
                  colourScheme.surfaceContainerHighest,
                  valueColor:
                  AlwaysStoppedAnimation<Color>(
                    colour,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleComparison() {
    final vehicles = _analytics.vehicleAnalytics;

    if (vehicles.isEmpty) {
      return _emptyChart(
        icon: Icons.directions_car_outlined,
        title: 'No vehicle analytics',
        message:
        'Vehicle comparison will appear after adding trips and fuel logs.',
      );
    }

    return Column(
      children: [
        for (int index = 0;
        index < vehicles.length;
        index++) ...[
          _vehicleAnalyticsCard(
            vehicle: vehicles[index],
            rank: index + 1,
          ),
          if (index < vehicles.length - 1)
            const SizedBox(height: 13),
        ],
      ],
    );
  }

  Widget _vehicleAnalyticsCard({
    required VehicleAnalyticsData vehicle,
    required int rank,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = _chartColour(rank - 1);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  vehicle.fuelType.toLowerCase() ==
                      'electric'
                      ? Icons.electric_car_rounded
                      : Icons.directions_car_filled_rounded,
                  color: accent,
                  size: 30,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle.vehicleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vehicle.fuelType,
                      style: textTheme.bodySmall?.copyWith(
                        color:
                        colourScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '#$rank',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _smallVehicleMetric(
                  label: 'Distance',
                  value:
                  '${_formatNumber(vehicle.distance)} km',
                ),
              ),
              Expanded(
                child: _smallVehicleMetric(
                  label: 'Fuel Cost',
                  value:
                  _formatCurrency(vehicle.fuelCost),
                ),
              ),
              Expanded(
                child: _smallVehicleMetric(
                  label: 'Mileage',
                  value:
                  '${_formatNumber(vehicle.averageMileage, decimals: 2)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: colourScheme.outlineVariant,
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Icon(
                Icons.route_outlined,
                size: 18,
                color: colourScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Text(
                '${vehicle.tripCount} trips',
                style: textTheme.bodySmall?.copyWith(
                  color: colourScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.local_gas_station_outlined,
                size: 18,
                color: colourScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Text(
                '${vehicle.fuelLogCount} fuel logs',
                style: textTheme.bodySmall?.copyWith(
                  color: colourScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallVehicleMetric({
    required String label,
    required String value,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: colourScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsCard() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final highestFuelMonth =
        _analytics.highestFuelCostMonth;

    final highestDistanceMonth =
        _analytics.highestDistanceMonth;

    final bestVehicle =
        _analytics.bestMileageVehicle;

    final commonFuel =
        _analytics.mostUsedFuelType;

    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: colourScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: colourScheme.onTertiaryContainer,
              ),
              const SizedBox(width: 10),
              Text(
                'Smart Insights',
                style: textTheme.titleMedium?.copyWith(
                  color:
                  colourScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          _insightRow(
            icon: Icons.payments_outlined,
            text: highestFuelMonth == null
                ? 'Add fuel logs to discover your highest fuel-spending month.'
                : '${highestFuelMonth.fullLabel} had the highest fuel cost at '
                '${_formatCurrency(highestFuelMonth.fuelCost)}.',
          ),
          const SizedBox(height: 14),
          _insightRow(
            icon: Icons.route_rounded,
            text: highestDistanceMonth == null
                ? 'Add trips to discover your highest-distance month.'
                : '${highestDistanceMonth.fullLabel} had the highest distance at '
                '${_formatNumber(highestDistanceMonth.distance)} km.',
          ),
          const SizedBox(height: 14),
          _insightRow(
            icon: Icons.speed_rounded,
            text: bestVehicle == null
                ? 'More trip and fuel data is needed to calculate your best-mileage vehicle.'
                : '${bestVehicle.vehicleName} currently has the best calculated mileage at '
                '${_formatNumber(bestVehicle.averageMileage, decimals: 2)} km/unit.',
          ),
          const SizedBox(height: 14),
          _insightRow(
            icon:
            Icons.local_gas_station_outlined,
            text: commonFuel == null
                ? 'Fuel-type insights will appear after recording fuel logs.'
                : '${commonFuel.name} is your most-recorded fuel type.',
          ),
        ],
      ),
    );
  }

  Widget _insightRow({
    required IconData icon,
    required String text,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 21,
          color: colourScheme.onTertiaryContainer,
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodyMedium?.copyWith(
              color: colourScheme.onTertiaryContainer,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyChart({
    required IconData icon,
    required String title,
    required String message,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 36,
      ),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: colourScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: colourScheme.onPrimaryContainer,
              size: 39,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colourScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoDataScreen() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        18,
        50,
        18,
        35,
      ),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 25,
            vertical: 42,
          ),
          decoration: BoxDecoration(
            color: colourScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: colourScheme.outlineVariant,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: colourScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.analytics_outlined,
                  size: 51,
                  color: colourScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'No analytics available',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Add vehicles, trips and fuel logs. '
                    'TravMateX will automatically build your '
                    'travel and fuel analytics.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: colourScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorScreen() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        Icon(
          Icons.error_outline_rounded,
          size: 75,
          color: colourScheme.error,
        ),
        const SizedBox(height: 18),
        Text(
          'Unable to load analytics',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          _errorMessage ?? 'Unknown error',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: colourScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: FilledButton.icon(
            onPressed: _loadAnalytics,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try Again'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: _loadAnalytics,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAnalytics,
        child: _errorMessage != null
            ? _buildErrorScreen()
            : !_analytics.hasData
            ? _buildNoDataScreen()
            : ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            18,
            16,
            18,
            38,
          ),
          children: [
            _buildHeroCard(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon: Icons.dashboard_outlined,
              title: 'Overall Summary',
              subtitle:
              'Your complete travel and fuel statistics.',
            ),

            const SizedBox(height: 16),

            _buildSummaryGrid(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon: Icons.show_chart_rounded,
              title: 'Monthly Fuel Cost',
              subtitle:
              'Track how your fuel spending changes over time.',
            ),

            const SizedBox(height: 16),

            _buildMonthlyFuelCostChart(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon: Icons.bar_chart_rounded,
              title: 'Monthly Distance',
              subtitle:
              'Compare the distance travelled each month.',
            ),

            const SizedBox(height: 16),

            _buildMonthlyDistanceChart(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon:
              Icons.pie_chart_outline_rounded,
              title: 'Fuel-Type Distribution',
              subtitle:
              'Understand the fuel types recorded in your logs.',
            ),

            const SizedBox(height: 16),

            _buildFuelTypeChart(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon: Icons
                  .local_gas_station_outlined,
              title: 'Fuel Station Usage',
              subtitle:
              'Stations and brands you visit most often.',
            ),

            const SizedBox(height: 16),

            _buildFuelStationUsage(),

            const SizedBox(height: 29),

            _sectionHeading(
              icon:
              Icons.directions_car_outlined,
              title: 'Vehicle Comparison',
              subtitle:
              'Compare distance, fuel cost and mileage by vehicle.',
            ),

            const SizedBox(height: 16),

            _buildVehicleComparison(),

            const SizedBox(height: 25),

            _buildInsightsCard(),
          ],
        ),
      ),
    );
  }
}