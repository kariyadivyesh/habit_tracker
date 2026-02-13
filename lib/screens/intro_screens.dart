import 'package:flutter/material.dart';

class IntroScreens extends StatefulWidget {
  final VoidCallback onFinish;

  const IntroScreens({super.key, required this.onFinish});

  @override
  State<IntroScreens> createState() => _IntroScreensState();
}

class _IntroScreensState extends State<IntroScreens> {
  final PageController _controller = PageController();
  int _index = 0;

  final List<_IntroPageData> pages = const [
    _IntroPageData(
      title: "Build Powerful Habits",
      subtitle: "Create routines and track them with beautiful streaks and stats.",
      icon: Icons.auto_graph_rounded,
    ),
    _IntroPageData(
      title: "See Your Week & Month",
      subtitle: "Weekly strip and calendar views keep your progress visible.",
      icon: Icons.calendar_month_rounded,
    ),
    _IntroPageData(
      title: "Reminders & Notes",
      subtitle:
          "Smart reminders and daily notes help you stay intentional every day.",
      icon: Icons.alarm_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withOpacity(0.12),
              theme.colorScheme.secondary.withOpacity(0.12),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              Text(
                'Habit Tracker',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final p = pages[i];
                    return AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        double scale = 1.0;

                        if (_controller.hasClients) {
                          final double page =
                              _controller.page ?? _controller.initialPage.toDouble();
                          final double diff = (page - i).abs();
                          final double raw = 1 - diff * 0.25;

                          if (raw < 0.85) {
                            scale = 0.85;
                          } else if (raw > 1.0) {
                            scale = 1.0;
                          } else {
                            scale = raw;
                          }
                        }

                        return Transform.scale(
                          scale: scale,
                          child: child,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 400),
                              child: Container(
                                key: ValueKey<int>(i),
                                height: 180,
                                width: 180,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      theme.colorScheme.primary.withOpacity(0.9),
                                      theme.colorScheme.secondary.withOpacity(0.9),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withOpacity(0.3),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    )
                                  ],
                                ),
                                child: Icon(
                                  p.icon,
                                  size: 90,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),
                            Text(
                              p.title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              p.subtitle,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  pages.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _index == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _index == i
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: widget.onFinish,
                      child: const Text('Skip'),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 140,
                      child: FilledButton(
                        onPressed: () {
                          if (_index == pages.length - 1) {
                            widget.onFinish();
                          } else {
                            _controller.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            );
                          }
                        },
                        child: Text(
                          _index == pages.length - 1 ? 'Get Started' : 'Next',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroPageData {
  final String title;
  final String subtitle;
  final IconData icon;

  const _IntroPageData({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}
