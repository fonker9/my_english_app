import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:my_english_app/app/app_name.dart';
import 'package:my_english_app/app/theme/app_colors.dart';
import 'package:my_english_app/app/theme/app_text_styles.dart';

/// Показывает книгу во время запуска сервисов, до создания роутера.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.initialize,
    required this.child,
  });

  final Future<void> Function() initialize;
  final Widget child;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  late final Future<void> _ready;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    // При долгой загрузке книга остаётся видимой до готовности сервисов.
    _ready = Future.wait<void>([widget.initialize(), _fade.forward()]);
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: FutureBuilder<void>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Не удалось запустить приложение.\nПопробуйте открыть его снова.',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: AppTextStyles.statusMessage,
              ),
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: snapshot.connectionState == ConnectionState.done
                ? widget.child
                : _buildLogo(),
          );
        },
      ),
    );
  }

  Widget _buildLogo() {
    const curve = Interval(0, 0.8, curve: Curves.easeOut);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: FadeTransition(
          opacity: _fade.drive(CurveTween(curve: curve)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/launcher/book.svg',
                  width: 176,
                  height: 176,
                  excludeFromSemantics: true,
                ),
                const Text(appName, style: AppTextStyles.screenTitle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
