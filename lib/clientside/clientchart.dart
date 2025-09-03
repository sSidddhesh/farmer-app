import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:math';

class AdvancedProductPriceChart extends StatefulWidget {
  const AdvancedProductPriceChart({super.key});

  @override
  _AdvancedProductPriceChartState createState() =>
      _AdvancedProductPriceChartState();
}

class _AdvancedProductPriceChartState extends State<AdvancedProductPriceChart> {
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
        (_spots
                    .map((e) => e.y)
                    .fold<num>(0, (prev, element) => max(prev, element)) +
                20)
            .toDouble();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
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
                  radius: 6,
                  color: color,
                  strokeWidth: 3,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.pinkAccent.withOpacity(0.3),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            gradient: LinearGradient(
              colors: [Colors.cyanAccent, Colors.indigoAccent],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductCard(String name, double price, Color color) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [color.withOpacity(0.85), color.withOpacity(0.55)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: Colors.white,
            child: Icon(Icons.shopping_cart, color: color),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            "₹${price.toStringAsFixed(2)}",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF0F2F5),
      appBar: AppBar(
        title: Text("Price Insights"),
        centerTitle: true,
        backgroundColor: Colors.green,
        elevation: 0,
      ),
      body:
          _isLoading
              ? Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  SizedBox(height: 20),
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: 16),
                    padding: EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepPurpleAccent.withOpacity(0.15),
                          blurRadius: 22,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    height: 260,
                    child: buildChart(),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: EdgeInsets.only(top: 12),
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
