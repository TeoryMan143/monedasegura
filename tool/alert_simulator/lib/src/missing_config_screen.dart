import 'package:flutter/material.dart';
import 'package:monedasegura/core/theme/app_theme.dart';
import 'package:monedasegura/core/ui/kit.dart';

import 'simulator_config.dart';

/// Shown when the environment variables are missing: says which ones and how to set them.
class MissingConfigScreen extends StatelessWidget {
  const MissingConfigScreen({required this.missing, super.key});

  final List<String> missing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.dialogL),
          child: AppPanel(
            title: 'Falta configurar la conexión',
            subtitle:
                'Faltan estas variables de entorno, o todavía tienen el texto de '
                'ejemplo (<ref>, <clave…>): ${missing.join(', ')}.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'El simulador lee la URL del proyecto y la clave de servicio al '
                  'arrancar. La clave de servicio está en Project Settings → API Keys '
                  '(service_role o secret). Nunca la pongas en env.json ni en git.',
                  style: AppText.bodyM.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpace.lg),
                Text('PowerShell', style: AppText.bodySSemiBold),
                const SizedBox(height: AppSpace.xs),
                // The URL comes from env.json, so nobody has to replace <ref> by hand.
                const _Code(
                  '\$env:${SimulatorConfig.urlVariable} = '
                  '(Get-Content ..\\..\\env.json | ConvertFrom-Json).SUPABASE_URL\n'
                  "\$env:${SimulatorConfig.keyVariable} = 'sb_secret_…'  "
                  '# la clave real del dashboard\n'
                  'flutter run -d windows',
                ),
                const SizedBox(height: AppSpace.lg),
                Text('macOS / Linux', style: AppText.bodySSemiBold),
                const SizedBox(height: AppSpace.xs),
                const _Code(
                  "export ${SimulatorConfig.urlVariable}='https://<ref>.supabase.co'\n"
                  "export ${SimulatorConfig.keyVariable}='<clave de servicio>'\n"
                  'flutter run -d macos   # o -d linux',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpace.md),
    decoration: BoxDecoration(
      color: AppColors.bgSurfaceSubtle,
      borderRadius: BorderRadius.circular(AppRadius.md),
    ),
    child: SelectableText(
      text,
      style: AppText.bodyS.copyWith(fontFamily: 'monospace'),
    ),
  );
}
