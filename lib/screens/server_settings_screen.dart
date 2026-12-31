import 'package:flutter/material.dart';

import '../services/pocketbase_service.dart';

class ServerSettingsScreen extends StatefulWidget {
  const ServerSettingsScreen({super.key, this.saveServerUrl});
  final Future<void> Function(String)? saveServerUrl;

  @override
  State<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends State<ServerSettingsScreen> {
  late final TextEditingController urlController;

  bool isSaving = false;
  String? errorMessage;
  String? successMessage;

  @override
  void initState() {
    super.initState();

    urlController = TextEditingController(text: PocketBaseService.pb.baseURL);
  }

  Future<void> saveUrl() async {
    if (isSaving) return;

    setState(() {
      isSaving = true;
      errorMessage = null;
      successMessage = null;
    });

    try {
      await (widget.saveServerUrl ?? PocketBaseService.saveServerUrl)(
        urlController.text,
      );

      if (!mounted) return;

      setState(() {
        urlController.text = PocketBaseService.pb.baseURL;
        successMessage = 'Връзката е успешна. Адресът на сървъра е запазен.';
      });
    } catch (error, stack) {
      PocketBaseService.logServerSettingsError(error, stack);
      if (!mounted) return;

      setState(() {
        errorMessage = PocketBaseService.serverSettingsErrorMessage(error);
      });
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки на сървъра')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Текущ сървър',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              SelectableText(PocketBaseService.pb.baseURL),
              const SizedBox(height: 32),
              TextField(
                controller: urlController,
                enabled: !isSaving,
                keyboardType: TextInputType.url,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Адрес на сървъра',
                  hintText: 'https://oneplus-enchilada.tailb36676.ts.net',
                  prefixIcon: Icon(Icons.dns_outlined),
                  border: OutlineInputBorder(),
                  helperText: 'Пълен HTTP/HTTPS адрес или IPv4 адрес за локалната мрежа.',
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: isSaving ? null : saveUrl,
                icon: isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  isSaving ? 'Проверка на връзката...' : 'Провери и запази',
                ),
              ),
              if (successMessage != null) ...[
                const SizedBox(height: 20),
                Text(
                  successMessage!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
              if (errorMessage != null) ...[
                const SizedBox(height: 20),
                Text(
                  errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
