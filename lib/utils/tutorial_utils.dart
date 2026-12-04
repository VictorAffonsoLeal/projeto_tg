import 'package:flutter/material.dart';

class TutorialUtils {
  static void showAppTutorial(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          backgroundColor: Colors.white,
          titlePadding: const EdgeInsets.only(top: 20, left: 24, right: 24, bottom: 8),
          title: const Row(
            children: [
              Icon(Icons.help_outline, color: Color(0xFF3B82F6), size: 24),
              SizedBox(width: 8),
              Text(
                'Como funciona?',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTutorialItem(
                    icon: Icons.touch_app,
                    iconColor: const Color(0xFFDC3545),
                    title: 'Botão S.O.S',
                    desc: 'Toque no grande botão central. Faremos uma contagem silenciosa de 10s antes de enviar o alerta e GPS.',
                  ),
                  const Divider(height: 24, color: Color(0xFFE2E8F0)),
                  _buildTutorialItem(
                    icon: Icons.shield_outlined,
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Coação (Falso Cancelar)',
                    desc: 'Se for ameaçado, dê um toque rápido no botão "Cancelar". A tela voltará ao normal, mas o S.O.S será enviado escondido.',
                  ),
                  const Divider(height: 24, color: Color(0xFFE2E8F0)),
                  _buildTutorialItem(
                    icon: Icons.check_circle_outline,
                    iconColor: const Color(0xFF10B981),
                    title: 'Cancelamento Real',
                    desc: 'Apertou sem querer? Pressione e segure o botão "Cancelar" por 2s para abortar.',
                  ),
                  const Divider(height: 24, color: Color(0xFFE2E8F0)),
                  _buildTutorialItem(
                    icon: Icons.calculate_outlined,
                    iconColor: const Color(0xFF3B82F6),
                    title: 'Modo Disfarce',
                    desc: 'Ative no seu perfil. O app vira uma Calculadora. Digite sua senha (ou 999) e "=" para revelar o botão SOS.',
                  ),
                  const Divider(height: 24, color: Color(0xFFE2E8F0)),
                  _buildTutorialItem(
                    icon: Icons.campaign,
                    iconColor: const Color(0xFF6366F1), // Indigo
                    title: 'Sirene de Pânico',
                    desc: 'O botão de megafone força o celular ao volume MÁXIMO para atrair atenção. Nas Configurações, você pode programá-lo para disparar automaticamente com o SOS. Só desliga com a mesma senha do modo disfarce.',
                  ),
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.only(bottom: 24, right: 24, left: 24),
          actions: [
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Entendi, fechar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        );
      },
    );
  }

  static Widget _buildTutorialItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                style: const TextStyle(color: Color(0xFF475569), fontSize: 14, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
