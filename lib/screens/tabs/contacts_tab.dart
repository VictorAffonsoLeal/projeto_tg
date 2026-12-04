import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:projeto_tg/services/auth_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_tg/utils/tutorial_utils.dart';

class ContactsTab extends StatelessWidget {
  const ContactsTab({super.key});

  void _showAddContactModal(BuildContext context, AuthService authService, int currentCount) {
    if (currentCount >= 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.info_outline, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Limite de 5 contatos atingido.', style: TextStyle(fontWeight: FontWeight.w600))),
            ],
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final relationController = TextEditingController();
    final emailController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Novo Contato de Emergência',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nome Completo', prefixIcon: Icon(Icons.person)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'Telefone (com DDD)', prefixIcon: Icon(Icons.phone)),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: relationController,
                decoration: const InputDecoration(labelText: 'Relação (Opcional)', prefixIcon: Icon(Icons.people)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'E-mail do Contato (Obrigatório para SOS)', prefixIcon: Icon(Icons.email)),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                onPressed: () async {
                  if (nameController.text.isNotEmpty && (phoneController.text.isNotEmpty || emailController.text.isNotEmpty)) {
                    await authService.addContact({
                      'name': nameController.text,
                      'phone': phoneController.text,
                      'relation': relationController.text,
                      'email': emailController.text,
                    });
                    if (context.mounted) Navigator.pop(context);
                  }
                },
                child: const Text('Cadastrar Contato'),
              ),
              const SizedBox(height: 20),
            ],
          ),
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
        title: const Text('Contatos de Emergência'),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => TutorialUtils.showAppTutorial(context),
            tooltip: 'Como funciona?',
          ),
          const Padding(
            padding: EdgeInsets.only(right: 15),
            child: Icon(Icons.drag_indicator, color: Colors.grey, size: 20),
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: authService.userDataStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final List<dynamic> contacts = List.from(userData['contacts'] ?? []);

          if (contacts.isEmpty) {
            return const Center(child: Text('Toque no + para adicionar contatos (Máx 5).', style: TextStyle(color: Color(0xFF64748B))));
          }

          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(12.0),
                child: Text(
                  'Segure e arraste para mudar a ordem de prioridade',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: contacts.length,
                  onReorder: (oldIndex, newIndex) async {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final item = contacts.removeAt(oldIndex);
                    contacts.insert(newIndex, item);
                    await authService.updateContactsList(contacts);
                  },
                  itemBuilder: (context, index) {
                    final contact = contacts[index] as Map<String, dynamic>;
                    return Dismissible(
                      key: ValueKey('contact_${contact['phone']}_$index'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDC3545),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      onDismissed: (direction) async {
                        await authService.removeContact(contact);
                      },
                      child: Card(
                        key: ValueKey('card_$index'),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: index == 0 ? const Color(0xFFDC3545) : const Color(0xFF3B82F6),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}º', 
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
                              ),
                            ),
                          ),
                          title: Text(contact['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          subtitle: Text(
                            '${contact['relation']} • ${contact['phone']}',
                            style: const TextStyle(color: Color(0xFF64748B)),
                          ),
                          trailing: const Icon(Icons.drag_handle, color: Color(0xFF94A3B8)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: StreamBuilder<DocumentSnapshot>(
        stream: authService.userDataStream,
        builder: (context, snapshot) {
          final userData = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          final List<dynamic> contacts = userData['contacts'] ?? [];
          return FloatingActionButton(
            backgroundColor: const Color(0xFF3B82F6),
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            onPressed: () => _showAddContactModal(context, authService, contacts.length),
            child: const Icon(Icons.add, color: Colors.white),
          );
        },
      ),
    );
  }
}
