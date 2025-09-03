import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

class StylishProductPriceChart extends StatefulWidget {
  const StylishProductPriceChart({super.key});

  @override
  _StylishProductPriceChartState createState() =>
      _StylishProductPriceChartState();
}

class _StylishProductPriceChartState extends State<StylishProductPriceChart> {
  bool _isLoading = true;
  List<FlSpot> _spots = [];
  List<String> _labels = [];
  Map<int, Color> _peakColors = {};
  List<Map<String, dynamic>> _products = [];

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    final firestore = FirebaseFirestore.instance;
    List<FlSpot> spots = [];
    List<String> labels = [];
    List<Map<String, dynamic>> products = [];
    Map<int, Color> peakColors = {};
    int index = 0;

    try {
      final categories = await firestore.collection('categories').get();

      for (var cat in categories.docs) {
        final productsSnapshot =
            await firestore
                .collection('categories')
                .doc(cat.id)
                .collection('products')
                .get();

        for (var prod in productsSnapshot.docs) {
          final data = prod.data();
          final name = data['name'] ?? 'Unnamed';
          final price = (data['price'] ?? 0).toDouble();

          spots.add(FlSpot(index.toDouble(), price));
          labels.add(name);
          products.add({'name': name, 'price': price});
          peakColors[index] =
              Colors.primaries[Random().nextInt(Colors.primaries.length)];
          index++;
        }
      }

      setState(() {
        _spots = spots;
        _labels = labels;
        _products = products;
        _peakColors = peakColors;
        _isLoading = false;
      });
    } catch (e) {
      print("Error: $e");
      setState(() => _isLoading = false);
    }
  }

  Widget buildChart() {
    final maxY =
        _spots.isNotEmpty ? _spots.map((e) => e.y).reduce(max) + 20 : 20;

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY.toDouble(),
        gridData: FlGridData(
          show: true,
          getDrawingHorizontalLine:
              (value) => FlLine(color: Colors.grey.shade300, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                int idx = value.toInt();
                if (idx >= 0 && idx < _labels.length) {
                  return Transform.rotate(
                    angle: -0.6,
                    child: Text(
                      _labels[idx],
                      style: TextStyle(fontSize: 10, color: Colors.black),
                    ),
                  );
                }
                return const Text('');
              },
              interval: 1,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget:
                  (value, _) => Text(
                    value.toInt().toString(),
                    style: TextStyle(fontSize: 10),
                  ),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: _spots,
            isCurved: true,
            barWidth: 3,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, index, barData, _) {
                final color = _peakColors[spot.x.toInt()] ?? Colors.blue;
                return FlDotCirclePainter(
                  radius: 5,
                  color: color,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [Colors.blue.withOpacity(0.3), Colors.transparent],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            gradient: LinearGradient(
              colors: [Colors.orange, Colors.deepPurple],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductCard(String name, double price, Color color) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      padding: EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.8), color.withOpacity(0.4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 12,
            offset: Offset(2, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.white,
            radius: 20,
            child: Icon(Icons.shopping_bag, color: color),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            "₹${price.toStringAsFixed(2)}",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text("📊 Product Price Overview"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.green,
      ),
      body:
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  SizedBox(height: 20),
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 16),
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurpleAccent.withOpacity(0.15),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    height: 260,
                    child: buildChart(),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.only(top: 10),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final product = _products[index];
                        return buildProductCard(
                          product['name'],
                          product['price'],
                          _peakColors[index] ?? Colors.teal,
                        );
                      },
                    ),
                  ),
                ],
              ),
    );
  }
}
