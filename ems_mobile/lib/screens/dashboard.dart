import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'add_transaction.dart';
import 'parse_sms_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<dynamic>> _transactionsFuture;
  late Future<Map<String, dynamic>> _budgetFuture;

  @override
  void initState() {
    super.initState();
    _refreshTransactions();
  }

  void _refreshTransactions() {
    setState(() {
      _transactionsFuture = ApiService.getTransactions();
      _budgetFuture = ApiService.getBudgetSummary();
    });
  }

  // Maps MySQL numerical category IDs to icons and styling configuration
  Map<String, dynamic> _getCategoryStyle(int categoryId) {
    switch (categoryId) {
      case 1:
        return {
          'label': 'Groceries',
          'icon': Icons.shopping_cart,
          'color': Colors.orange,
        };
      case 2:
        return {
          'label': 'Utilities',
          'icon': Icons.lightbulb,
          'color': Colors.yellow[700]!,
        };
      case 3:
        return {
          'label': 'Transport',
          'icon': Icons.directions_car,
          'color': Colors.blue,
        };
      case 4:
        return {
          'label': 'Entertainment',
          'icon': Icons.movie,
          'color': Colors.purple,
        };
      default:
        return {'label': 'Other', 'icon': Icons.payment, 'color': Colors.grey};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'My Finances',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.sms, color: Colors.deepPurple),
            tooltip: 'Paste M-Pesa SMS',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ParseSmsScreen()),
              );
              _refreshTransactions(); // Refreshes dashboard when you come back!
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. The Main Balance Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A00E0), Color(0xFF8E2DE2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.deepPurple.withValues(alpha: 0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    // Dynamically rendering totals or default summary value
                    FutureBuilder<List<dynamic>>(
                      future: _transactionsFuture,
                      builder: (context, snapshot) {
                        double totalExpenses = 0.0;
                        if (snapshot.hasData) {
                          for (var t in snapshot.data!) {
                            totalExpenses += double.parse(
                              t['amount'].toString(),
                            );
                          }
                        }
                        // Fallback math displaying dynamic tracking context
                        double runningBalance = 14500.0 - totalExpenses;
                        return Text(
                          'Ksh ${runningBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // --- NEW BUDGET TRACKING UI ---
              const Text(
                'Monthly Budgets',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _budgetFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Colors.deepPurple,
                        ),
                      );
                    }

                    final spentData = snapshot.data ?? {};

                    // Displaying default limits for presentation showcase
                    return ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _buildBudgetCard(
                          'Groceries',
                          Icons.shopping_cart,
                          Colors.orange,
                          spentData['1'] ?? 0.0,
                          10000.0,
                        ),
                        _buildBudgetCard(
                          'Transport',
                          Icons.directions_car,
                          Colors.blue,
                          spentData['3'] ?? 0.0,
                          5000.0,
                        ),
                        _buildBudgetCard(
                          'Utilities',
                          Icons.lightbulb,
                          Colors.yellow[700]!,
                          spentData['2'] ?? 0.0,
                          3000.0,
                        ),
                        _buildBudgetCard(
                          'Entertainment',
                          Icons.movie,
                          Colors.purple,
                          spentData['4'] ?? 0.0,
                          2500.0,
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),

              // 2. Recent Transactions Header
              const Text(
                'Recent Transactions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // 3. Dynamic Database Stream builder
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _refreshTransactions(),
                  child: FutureBuilder<List<dynamic>>(
                    future: _transactionsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Colors.deepPurple,
                          ),
                        );
                      } else if (snapshot.hasError ||
                          !snapshot.hasData ||
                          snapshot.data!.isEmpty) {
                        return ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.15,
                            ),
                            const Center(
                              child: Text(
                                'No recent transactions found.',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        );
                      }

                      final items = snapshot.data!;
                      return ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final int catId = item['category_id'] ?? 5;
                          final style = _getCategoryStyle(catId);
                          final double parsedAmount = double.parse(
                            item['amount'].toString(),
                          );

                          return _buildTransactionTile(
                            item['merchant']?.toString().toUpperCase() ??
                                'UNKNOWN TRANSACTION',
                            style['label'],
                            '-Ksh ${parsedAmount.toStringAsFixed(2)}',
                            style['icon'],
                            style['color'],
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // 4. Trigger reload pipeline when popping back from AddTransactionScreen
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTransactionScreen(),
            ),
          );
          // Triggers auto refresh execution when route completes saving successfully
          _refreshTransactions();
        },
      ),
    );
  }

  Widget _buildTransactionTile(
    String title,
    String category,
    String amount,
    IconData icon,
    Color iconColor,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      elevation: 0,
      color: Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: iconColor.withValues(alpha: 0.15),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          category,
          style: TextStyle(color: Colors.grey[600], fontSize: 13),
        ),
        trailing: Text(
          amount,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.redAccent,
          ),
        ),
      ),
    );
  }

  // --- NEW BUDGET HELPER WIDGET ---
  Widget _buildBudgetCard(
    String title,
    IconData icon,
    Color color,
    num spentNum,
    double limit,
  ) {
    double spent = spentNum.toDouble();
    double percent = (spent / limit).clamp(0.0, 1.0);
    bool isWarning = percent > 0.8; // Turns red if over 80%

    return Container(
      width: 160,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: percent,
            backgroundColor: Colors.grey[200],
            color: isWarning ? Colors.redAccent : color,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
          const SizedBox(height: 8),
          Text(
            'Ksh ${spent.toStringAsFixed(0)} / ${limit.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
