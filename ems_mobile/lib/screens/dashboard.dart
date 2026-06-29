import 'package:flutter/material.dart';
import 'add_transaction.dart'; // The new import!

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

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
                    colors: [
                      Color(0xFF4A00E0),
                      Color(0xFF8E2DE2),
                    ], // Modern purple gradient
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.deepPurple.withValues(
                        alpha: 0.3,
                      ), // Using the modern transparency fix
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Ksh 14,500.00',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // 2. Recent Transactions Header
              const Text(
                'Recent Transactions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // 3. The Transactions List
              Expanded(
                child: ListView(
                  children: [
                    _buildTransactionTile(
                      'NAIVAS SUPERMARKET',
                      'Groceries',
                      '-Ksh 3,450.50',
                      Icons.shopping_cart,
                      Colors.orange,
                    ),
                    _buildTransactionTile(
                      'KPLC TOKENS',
                      'Utilities',
                      '-Ksh 1,000.00',
                      Icons.lightbulb,
                      Colors.yellow[700]!,
                    ),
                    _buildTransactionTile(
                      'SALARY',
                      'Income',
                      '+Ksh 50,000.00',
                      Icons.account_balance_wallet,
                      Colors.green,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),

      // 4. The Floating Action Button added here!
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepPurple,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTransactionScreen(),
            ),
          );
        },
      ),
    );
  }

  // A helper widget to make our transaction list look clean and uniform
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
          backgroundColor: iconColor.withValues(
            alpha: 0.15,
          ), // Using the modern transparency fix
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
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: amount.startsWith('+') ? Colors.green : Colors.redAccent,
          ),
        ),
      ),
    );
  }
}
