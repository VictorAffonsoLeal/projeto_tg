import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:projeto_tg/utils/tutorial_utils.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  bool _isProcessing = false;

  Future<void> _pickAndSaveImage(AuthService authService) async {
    final picker = ImagePicker();
    // Redimensionamos a imagem para garantir que o Base64 não exceda o limite do Firestore (1MB)
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400, 
      maxHeight: 400,
      imageQuality: 85,
    );

    if (image == null) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Converte a imagem para bytes
      final bytes = await File(image.path).readAsBytes();
      // Converte bytes para String Base64
      final String base64Image = base64Encode(bytes);

      // Salva no Firestore via AuthService
      await authService.updateProfilePhoto(base64Image);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white),
                SizedBox(width: 12),
                Expanded(child: Text('Foto de perfil atualizada com sucesso!', style: TextStyle(fontWeight: FontWeight.w600))),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Erro ao processar imagem: $e', style: const TextStyle(fontWeight: FontWeight.w600))),
              ],
            ),
            backgroundColor: const Color(0xFFDC3545),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _showNotificationModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Preferências de Notificação',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                title: const Text('Notificações Push'),
                value: true,
                onChanged: (val) {},
              ),
              SwitchListTile(
                title: const Text('Alertas Sonoros'),
                value: true,
                onChanged: (val) {},
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Fechar'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _editPhoneDialog(BuildContext context, AuthService authService, String currentPhone) {
    final controller = TextEditingController(text: currentPhone);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Editar Telefone'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Novo Telefone'),
            keyboardType: TextInputType.phone,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                await authService.updatePhoneNumber(controller.text);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Meu Perfil'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => TutorialUtils.showAppTutorial(context),
            tooltip: 'Como funciona?',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => authService.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: authService.userDataStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Dados não encontrados.'));
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final String name = userData['name'] ?? 'Usuário';
          final String email = userData['email'] ?? '';
          final String phone = userData['phone'] ?? 'Não informado';
          final String? photoBase64 = userData['photoBase64'];

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              // Foto de Perfil com Base64
              Center(
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          )
                        ]
                      ),
                      child: CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.white,
                        backgroundImage: photoBase64 != null 
                            ? MemoryImage(base64Decode(photoBase64)) 
                            : null,
                        child: photoBase64 == null
                            ? const Icon(Icons.person, size: 60, color: Color(0xFF94A3B8))
                            : null,
                      ),
                    ),
                    if (_isProcessing)
                      const Positioned.fill(
                        child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
                      ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      child: GestureDetector(
                        onTap: () => _pickAndSaveImage(authService),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF3B82F6),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Nome e Email
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.settings, color: Color(0xFF3B82F6)),
                      title: const Text('Configurações da Conta', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                      trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                      onTap: () {
                        Navigator.pushNamed(context, '/account_settings');
                      },
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    ListTile(
                      leading: const Icon(Icons.notifications, color: Color(0xFF3B82F6)),
                      title: const Text('Preferências de Notificação', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                      trailing: const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                      onTap: () => _showNotificationModal(context),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
              const Padding(
                padding: EdgeInsets.only(left: 8.0),
                child: Text(
                  'DADOS PESSOAIS',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 1),
                ),
              ),
              const SizedBox(height: 10),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    ListTile(
                      title: const Text('Nome', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                      subtitle: Text(name, style: const TextStyle(fontSize: 16, color: Color(0xFF0F172A), fontWeight: FontWeight.w500)),
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    ListTile(
                      title: const Text('E-mail', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                      subtitle: Text(email, style: const TextStyle(fontSize: 16, color: Color(0xFF0F172A), fontWeight: FontWeight.w500)),
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                    ListTile(
                      title: const Text('Telefone', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                      subtitle: Text(phone, style: const TextStyle(fontSize: 16, color: Color(0xFF0F172A), fontWeight: FontWeight.w500)),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF3B82F6)),
                        onPressed: () => _editPhoneDialog(context, authService, phone),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
