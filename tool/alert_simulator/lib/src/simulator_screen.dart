import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:monedasegura/core/theme/app_theme.dart';
import 'package:monedasegura/core/ui/kit.dart';

import 'simulated_alert.dart';
import 'simulator_client.dart';
import 'simulator_controller.dart';

/// The alert simulator: raises pending alerts in the project so every analyst gets a
/// notification (HU-06, HU-16). A local demo tool, never part of the app.
class SimulatorScreen extends ConsumerWidget {
  const SimulatorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(simulatorConfigProvider);
    final state = ref.watch(simulatorProvider);
    final controller = ref.read(simulatorProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: Padding(
        padding: const EdgeInsets.all(AppLayout.contentPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Simulador de alertas IA', style: AppText.h1),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Crea alertas pendientes con la función simulate_ai_alert de la base. '
              'Cada una le llega a todos los analistas como notificación.',
              style: AppText.bodyM.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppLayout.blockGap),
            // Controls on the left, the history with the whole height on the right.
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: _controlsWidth,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _KeyBanner(
                            looksPublishable: config.looksPublishable,
                            host: config.host,
                          ),
                          const SizedBox(height: AppSpace.lg),
                          _Actions(state: state, controller: controller),
                          if (state.failure case final failure?) ...[
                            const SizedBox(height: AppSpace.lg),
                            _FailureBanner(
                              failure: failure,
                              onClose: controller.dismissFailure,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppLayout.blockGap),
                  Expanded(child: _History(alerts: state.alerts)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.state, required this.controller});

  final SimulatorState state;
  final SimulatorController controller;

  @override
  Widget build(BuildContext context) {
    final time = DateFormat.Hm('es');
    final nextAt = state.nextAt;
    return AppPanel(
      title: 'Generar',
      subtitle: nextAt == null
          ? 'A mano, o una cada cierto tiempo mientras esta ventana esté abierta.'
          : 'Automático: una cada ${_minutes(state.interval)} · la próxima a las '
                '${time.format(nextAt)}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            label: 'Generar 1 alerta',
            icon: AppIcons.ai,
            expand: true,
            loading: state.busy,
            onPressed: state.busy ? null : controller.generate,
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton(
            label: 'Generar 5',
            variant: AppButtonVariant.secondary,
            expand: true,
            onPressed: state.busy ? null : () => controller.generate(count: 5),
          ),
          const SizedBox(height: AppSpace.xl),
          AppSegmented<Duration>(
            label: 'Automático cada',
            small: true,
            value: state.interval,
            onChanged: controller.setInterval,
            segments: [
              for (final interval in autoIntervals)
                AppSegment(value: interval, label: _minutes(interval)),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          AppButton(
            label: state.auto ? 'Detener automático' : 'Iniciar automático',
            icon: state.auto ? AppIcons.close : AppIcons.refresh,
            expand: true,
            variant: state.auto
                ? AppButtonVariant.danger
                : AppButtonVariant.secondary,
            onPressed: state.auto ? controller.stopAuto : controller.startAuto,
          ),
        ],
      ),
    );
  }
}

/// «1 min», «2 min».
String _minutes(Duration interval) => '${interval.inMinutes} min';

/// The left column: the key notice, the actions and the last failure.
const _controlsWidth = 360.0;

/// Which project receives the alerts, or a warning when the key is the app's.
class _KeyBanner extends StatelessWidget {
  const _KeyBanner({required this.looksPublishable, required this.host});

  final bool looksPublishable;
  final String host;

  @override
  Widget build(BuildContext context) => InlineBanner(
    tone: looksPublishable ? StatusTone.danger : StatusTone.warning,
    title: looksPublishable
        ? 'Esa clave no es la de servicio'
        : 'Conectado a $host con la clave de servicio',
    message: looksPublishable
        ? 'Es la clave anon o publishable de la app: la base no deja que ejecute '
              'la función. Usa la service_role o la secret.'
        : 'Solo para demos y pruebas en tu equipo. Las alertas son reales en esa '
              'base y las ven todos los analistas.',
  );
}

class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure, required this.onClose});

  final SimulatorFailure failure;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final (title, message) = switch (failure.kind) {
      SimulatorFailureKind.unauthorized => (
        'La base no aceptó la clave',
        'Usa la clave de servicio (service_role o secret) del proyecto, no la anon.',
      ),
      SimulatorFailureKind.functionMissing => (
        'La función no está en la base',
        'Aplica la migración 20261128120000_simulate_ai_alert.sql a este proyecto.',
      ),
      SimulatorFailureKind.seedMissing => (
        'Falta el generador del seed',
        'La función usa los textos de supabase/seed/generator.sql: ejecútalo una vez '
            'en este proyecto.',
      ),
      SimulatorFailureKind.noCandidate => (
        'No hay transacciones para alertar',
        'Todas las transacciones de los últimos 30 días ya tienen una alerta.',
      ),
      SimulatorFailureKind.network => (
        'Sin conexión con el proyecto',
        'Revisa tu conexión y la URL de SUPABASE_URL.',
      ),
      SimulatorFailureKind.unknown => (
        'La base rechazó la alerta',
        failure.detail ?? 'Error desconocido.',
      ),
    };
    return InlineBanner(
      tone: StatusTone.danger,
      title: title,
      message: failure.kind == SimulatorFailureKind.unknown
          ? message
          : '$message (${failure.detail})',
      onClose: onClose,
      // The banner text cannot be selected: this puts the details in the clipboard.
      action: AppButton(
        label: 'Copiar detalle',
        variant: AppButtonVariant.secondary,
        size: AppButtonSize.s,
        onPressed: () => Clipboard.setData(
          ClipboardData(text: '${failure.kind.name}: ${failure.detail}'),
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.alerts});

  final List<SimulatedAlert> alerts;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      title: 'Alertas creadas en esta sesión',
      subtitle: alerts.isEmpty
          ? null
          : '${alerts.length} · las más recientes primero',
      expand: true,
      padding: EdgeInsets.zero,
      child: alerts.isEmpty
          ? const SingleChildScrollView(
              child: EmptyState(
                title: 'Todavía no creaste alertas',
                message:
                    'Pulsa «Generar 1 alerta». Aparecerá aquí, en la bandeja de '
                    'alertas y en la campana de cada analista.',
                icon: AppIcons.ai,
              ),
            )
          : ListView.separated(
              itemCount: alerts.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) => _AlertRow(alert: alerts[index]),
            ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({required this.alert});

  final SimulatedAlert alert;

  @override
  Widget build(BuildContext context) {
    final type = alert.suggestedType;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xl,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          ScoreBadge(score: alert.score),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${alert.code} · ${alert.customerName}',
                  style: AppText.bodyMSemiBold,
                ),
                Text(
                  '${type.code} ${type.label} · TX-${alert.transactionId} · '
                  '${alert.reasons} razones',
                  style: AppText.bodyS.copyWith(color: AppColors.textSecondary),
                ),
                Text(
                  alert.summary,
                  style: AppText.bodyS.copyWith(color: AppColors.textTertiary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(
                label: '${alert.notifiedAnalysts} notificaciones',
                tone: StatusTone.info,
                icon: AppIcons.bell,
                small: true,
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                DateFormat.Hms('es').format(alert.generatedAt),
                style: AppText.bodyS.copyWith(color: AppColors.textTertiary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
