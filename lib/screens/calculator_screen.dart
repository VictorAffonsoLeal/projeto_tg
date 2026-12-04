import 'package:flutter/material.dart';
import 'package:projeto_tg/screens/main_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  String _output = "0";
  String _expression = "";

  void _numClick(String text) {
    setState(() {
      if (_expression == "Error") _expression = "";
      _expression += text;
      _output = _expression;
    });
  }

  void _clear() {
    setState(() {
      _expression = "";
      _output = "0";
    });
  }

  Future<void> _evaluate() async {
    final prefs = await SharedPreferences.getInstance();
    final String userPasscode = prefs.getString('disguise_passcode') ?? '999';

    // GATILHO SECRETO: Senha do Usuário OU 999 (Emergência)
    if (_expression == userPasscode || _expression == "999") {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MainScreen()),
        );
      }
      return;
    }

    // Lógica básica de cálculo para disfarce
    try {
      double result = _simpleCalculate(_expression);
      setState(() {
        _output = result.toString().replaceAll(".0", "");
        _expression = _output;
      });
    } catch (e) {
      setState(() {
        _output = "Error";
        _expression = "";
      });
    }
  }

  double _simpleCalculate(String expr) {
    if (expr.contains('+')) {
      var parts = expr.split('+');
      return double.parse(parts[0]) + double.parse(parts[1]);
    } else if (expr.contains('-')) {
      var parts = expr.split('-');
      return double.parse(parts[0]) - double.parse(parts[1]);
    } else if (expr.contains('*')) {
      var parts = expr.split('*');
      return double.parse(parts[0]) * double.parse(parts[1]);
    } else if (expr.contains('/')) {
      var parts = expr.split('/');
      return double.parse(parts[0]) / double.parse(parts[1]);
    }
    return double.parse(expr);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8), // Fundo claro suave como no ícone
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            // Display da Calculadora
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              alignment: Alignment.centerRight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Text(
                  _output,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 48,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Linhas de Botões
            _buildButtonRow(['7', '8', '9', '/']),
            _buildButtonRow(['4', '5', '6', '*']),
            _buildButtonRow(['1', '2', '3', '-']),
            _buildButtonRow(['C', '0', '=', '+']),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildButtonRow(List<String> labels) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: labels.map((label) {
          final bool isClear = label == 'C';
          final bool isEquals = label == '=';
          final bool isOperator = _isOperator(label) && !isEquals;

          // Cores alinhadas com o ícone:
          // Vermelho de Alerta / Ação para '=' ou 'C'
          // Azul de Operação para operadores (+, -, *, /)
          // Branco / Neutro para dígitos numéricos
          Color btnBg;
          Color txtColor;

          if (isEquals) {
            btnBg = const Color(0xFFDC3545); // Vermelho de destaque do ícone
            txtColor = Colors.white;
          } else if (isClear) {
            btnBg = const Color(0xFFFFEBEF);
            txtColor = const Color(0xFFDC3545);
          } else if (isOperator) {
            btnBg = const Color(0xFF8192A9); // Azul-acinzentado do ícone
            txtColor = Colors.white;
          } else {
            btnBg = Colors.white; // Botões numéricos em cartão branco
            txtColor = const Color(0xFF0F172A);
          }

          return SizedBox(
            width: 72,
            height: 72,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                backgroundColor: btnBg,
                foregroundColor: txtColor,
                elevation: isEquals ? 3 : 1,
                shadowColor: isEquals
                    ? const Color(0xFFDC3545).withValues(alpha: 0.4)
                    : const Color(0xFF0F172A).withValues(alpha: 0.08),
                padding: EdgeInsets.zero,
              ),
              onPressed: () {
                if (label == 'C') {
                  _clear();
                } else if (label == '=') {
                  _evaluate();
                } else {
                  _numClick(label);
                }
              },
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: (isEquals || isOperator || isClear)
                      ? FontWeight.bold
                      : FontWeight.w600,
                  color: txtColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  bool _isOperator(String label) {
    return ['/', '*', '-', '+', '='].contains(label);
  }
}
