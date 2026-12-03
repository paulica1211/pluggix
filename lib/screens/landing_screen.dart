import 'package:flutter/material.dart';

import '../state/scope.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [PColors.purple, PColors.navy],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, c) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const SizedBox(height: 40),
                      const Icon(Icons.check_circle_outline_rounded, size: 96, color: white),
                      const SizedBox(height: 12),
                      const Text('Pluggix',
                          style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: white, letterSpacing: -1)),
                      const SizedBox(height: 10),
                      const Text('Klarar du provet?\nKlart du gör.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 24, color: white, height: 1.3, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 32),
                      for (final t in const [
                        'Öva läsförståelse, skrivande och tal',
                        'Lär dig av kommenterade exempel',
                        'Följ hur du utvecklas',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(children: [
                            const Icon(Icons.check_circle, color: white, size: 22),
                            const SizedBox(width: 12),
                            Expanded(child: Text(t, style: const TextStyle(color: white, fontSize: 16))),
                          ]),
                        ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: white, foregroundColor: PColors.deep),
                          onPressed: () => AppScope.store(context).onboarded = true,
                          icon: const Text('Börja öva'),
                          label: const Icon(Icons.arrow_forward),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Column(children: [
                          Pill('Provset 1 gratis', color: PColors.deep, background: white),
                          SizedBox(height: 8),
                          Text(
                            'Testa ett helt provset i varje modul utan kostnad. Ett pass ger full tillgång till alla provset.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: white, height: 1.4),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
