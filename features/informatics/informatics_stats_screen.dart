import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:workxchange/core/models/statistics_model.dart';
import 'package:workxchange/core/services/statistics_service.dart';

// Enum for selectable graph variables
enum GraphVariable { averageSalary, jobCount, hiringRatio }

extension on GraphVariable {
  String get displayName {
    switch (this) {
      case GraphVariable.averageSalary: return 'Avg Salary';
      case GraphVariable.jobCount: return 'Job Count';
      case GraphVariable.hiringRatio: return 'Hiring Ratio';
    }
  }
  Color get graphColor {
    switch (this) {
      case GraphVariable.averageSalary: return Colors.blueAccent;
      case GraphVariable.jobCount: return Colors.green;
      case GraphVariable.hiringRatio: return Colors.orangeAccent;
    }
  }
}

class InformaticsStatsScreen extends StatefulWidget {
  const InformaticsStatsScreen({super.key});

  @override
  State<InformaticsStatsScreen> createState() => _InformaticsStatsScreenState();
}

class _InformaticsStatsScreenState extends State<InformaticsStatsScreen> {
  final StatisticsService _statisticsService = StatisticsService();
  bool _isLoading = true;
  String? _errorMessage;
  List<StoredCategoryStats> _allCategoryStats = [];
  StoredSkillCounts? _skillCounts;
  StatisticsMeta? _metaData;
  GraphVariable _selectedVariable = GraphVariable.jobCount;

  @override
  void initState() {
    super.initState();
    _fetchStatisticsData();
  }

  Future<void> _fetchStatisticsData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _statisticsService.getAllCategoryStatistics(),
        _statisticsService.getSkillCounts(),
        _statisticsService.getStatisticsMeta(),
      ]);
      if (mounted) {
        setState(() {
          _allCategoryStats = results[0] as List<StoredCategoryStats>;
          _skillCounts = results[1] as StoredSkillCounts?;
          _metaData = results[2] as StatisticsMeta?;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Market Statistics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _fetchStatisticsData,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) return Center(child: Text("Error: $_errorMessage"));
    if (_allCategoryStats.isEmpty) return const Center(child: Text("No statistics data available."));

    final lastUpdated = _metaData != null
        ? 'Last Updated: ${DateFormat.yMd().add_jm().format(_metaData!.lastPublishedOverall.toDate())}'
        : 'Last Updated: Unknown';

    return RefreshIndicator(
      onRefresh: _fetchStatisticsData,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text(lastUpdated, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
          const SizedBox(height: 20),
          _buildVariableSelector(),
          const SizedBox(height: 20),
          Text('${_selectedVariable.displayName} by Category', style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
          _buildDynamicCategoryChart(),
          const SizedBox(height: 30),
          if (_skillCounts != null) ...[
            Text('Top Skills Demand', style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            _buildTopSkillsList(_skillCounts!),
          ],
        ],
      ),
    );
  }

  Widget _buildVariableSelector() {
    return Center(
      child: ToggleButtons(
        isSelected: GraphVariable.values.map((v) => v == _selectedVariable).toList(),
        onPressed: (index) => setState(() => _selectedVariable = GraphVariable.values[index]),
        borderRadius: BorderRadius.circular(8.0),
        children: GraphVariable.values.map((v) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(v.displayName),
        )).toList(),
      ),
    );
  }

  Widget _buildDynamicCategoryChart() {
    final sortedStats = List<StoredCategoryStats>.from(_allCategoryStats);
    switch (_selectedVariable) {
      case GraphVariable.averageSalary: sortedStats.sort((a, b) => b.averageSalary.compareTo(a.averageSalary)); break;
      case GraphVariable.jobCount: sortedStats.sort((a, b) => b.jobCount.compareTo(a.jobCount)); break;
      case GraphVariable.hiringRatio: sortedStats.sort((a, b) => b.averageHiringRatio.compareTo(a.averageHiringRatio)); break;
    }

    final barGroups = sortedStats.asMap().entries.map((entry) {
      final index = entry.key;
      final stat = entry.value;
      double value;
      switch (_selectedVariable) {
        case GraphVariable.averageSalary: value = stat.averageSalary; break;
        case GraphVariable.jobCount: value = stat.jobCount.toDouble(); break;
        case GraphVariable.hiringRatio: value = stat.averageHiringRatio; break;
      }
      return BarChartGroupData(
        x: index,
        barRods: [BarChartRodData(toY: value, color: _selectedVariable.graphColor, width: 16)],
      );
    }).toList();

    double maxY = barGroups.map((g) => g.barRods.first.toY).fold(0.0, (max, v) => v > max ? v : max);
    maxY = _selectedVariable == GraphVariable.hiringRatio ? 1.0 : (maxY * 1.1).ceilToDouble();

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AspectRatio(
          aspectRatio: 1.7,
          child: BarChart(
            BarChartData(
              maxY: maxY,
              barGroups: barGroups,
              borderData: FlBorderData(show: false),
              gridData: const FlGridData(show: true, drawVerticalLine: false),
              titlesData: FlTitlesData(
                show: true, topTitles: const AxisTitles(), rightTitles: const AxisTitles(),
                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 45, getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index >= sortedStats.length) return const SizedBox.shrink();
                  return SideTitleWidget(meta: meta, space: 4, child: Transform.rotate(angle: -0.7, child: Text(sortedStats[index].categoryName, style: const TextStyle(fontSize: 10))));
                })),
                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 50, getTitlesWidget: (value, meta) {
                  if (value == 0 || value == meta.max) return const SizedBox.shrink();
                  String text;
                  if (_selectedVariable == GraphVariable.averageSalary) text = NumberFormat.compactSimpleCurrency().format(value);
                  else if (_selectedVariable == GraphVariable.hiringRatio) text = NumberFormat.percentPattern().format(value);
                  else text = value.toInt().toString();
                  return Text(text, style: const TextStyle(fontSize: 10));
                })),
              ),
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final stat = sortedStats[groupIndex];
                    String text;
                    if (_selectedVariable == GraphVariable.averageSalary) text = NumberFormat.simpleCurrency().format(rod.toY);
                    else if (_selectedVariable == GraphVariable.hiringRatio) text = NumberFormat.percentPattern().format(rod.toY);
                    else text = rod.toY.toInt().toString();
                    return BarTooltipItem('${stat.categoryName}\n', const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), children: [TextSpan(text: text, style: const TextStyle(color: Colors.yellow))]);
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopSkillsList(StoredSkillCounts skillData) {
    final topSkills = (skillData.counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).take(15);
    final maxCount = topSkills.isNotEmpty ? topSkills.first.value : 1;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Top ${topSkills.length} Skills by Mention', style: Theme.of(context).textTheme.titleMedium),
            ...topSkills.map((entry) => ListTile(
              dense: true,
              title: Text(entry.key),
              trailing: Text(entry.value.toString()),
              subtitle: LinearProgressIndicator(value: entry.value / maxCount),
            )),
          ],
        ),
      ),
    );
  }
}