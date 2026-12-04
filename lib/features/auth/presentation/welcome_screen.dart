import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/auth_widgets.dart';

class _OnboardPage {
  const _OnboardPage({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.chips,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final List<(IconData, String)> chips;
}

const _pages = [
  _OnboardPage(
    icon: Icons.calendar_month_rounded,
    title: 'Lịch học & deadline\ngọn trong một nơi',
    description: 'Thêm lịch học, hạn nộp bài theo ngày giờ, xem theo tuần và đánh dấu hoàn thành chỉ với một chạm.',
    color: AppColors.primary,
    chips: [
      (Icons.school_outlined, 'Lịch học'),
      (Icons.assignment_outlined, 'Deadline'),
    ],
  ),
  _OnboardPage(
    icon: Icons.sticky_note_2_rounded,
    title: 'Ghi chú nhanh,\nphân màu & ghim',
    description: 'Ghi lại ý tưởng tức thì, chọn màu thẻ để phân nhóm, ghim điều quan trọng lên đầu và tìm kiếm theo từ khóa.',
    color: AppColors.accent,
    chips: [
      (Icons.push_pin_outlined, 'Ghim'),
      (Icons.palette_outlined, 'Màu thẻ'),
    ],
  ),
  _OnboardPage(
    icon: Icons.cloud_sync_rounded,
    title: 'Nhắc việc đúng giờ,\nđồng bộ đám mây',
    description: 'Nhận thông báo kể cả khi đóng app hoặc mất mạng. Dữ liệu tự đồng bộ giữa các thiết bị khi có kết nối.',
    color: AppColors.secondary,
    chips: [
      (Icons.notifications_active_outlined, 'Nhắc nhở'),
      (Icons.wifi_off_outlined, 'Offline'),
    ],
  ),
];

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_isLast) {
      Navigator.pushNamed(context, AppRoutes.signUp);
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Thanh trên cùng: logo + bỏ qua
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
              child: Row(
                children: [
                  const AppLogo(size: 36),
                  const SizedBox(width: 10),
                  const Text(
                    'SmartNote',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: _isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: _isLast
                          ? null
                          : () => _controller.animateToPage(
                              _pages.length - 1,
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeOutCubic,
                            ),
                      child: const Text('Bỏ qua'),
                    ),
                  ),
                ],
              ),
            ),

            // Nội dung giới thiệu
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => _OnboardView(page: _pages[i]),
              ),
            ),

            // Chấm chỉ trang
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),

            // Nút hành động
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
              child: Column(
                children: [
                  FilledButton(
                    onPressed: _next,
                    child: Text(_isLast ? 'Bắt đầu ngay' : 'Tiếp tục'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.signIn),
                    child: const Text('Tôi đã có tài khoản'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardView extends StatelessWidget {
  const _OnboardView({required this.page});

  final _OnboardPage page;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = (constraints.maxHeight * 0.48).clamp(160.0, 300.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _Illustration(page: page, size: art),
              const SizedBox(height: 28),
              Text(
                page.title,
                textAlign: TextAlign.center,
                style: textTheme.headlineMedium?.copyWith(height: 1.2),
              ),
              const SizedBox(height: 12),
              Text(
                page.description,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Minh họa vẽ bằng widget (không cần file ảnh).
class _Illustration extends StatelessWidget {
  const _Illustration({required this.page, required this.size});

  final _OnboardPage page;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.2,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Vòng tròn nền
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: page.color.withValues(alpha: 0.08),
            ),
          ),
          Container(
            width: size * 0.7,
            height: size * 0.7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: page.color.withValues(alpha: 0.14),
            ),
          ),
          // Thẻ icon chính
          Container(
            width: size * 0.42,
            height: size * 0.42,
            decoration: BoxDecoration(
              color: page.color,
              borderRadius: BorderRadius.circular(size * 0.12),
              boxShadow: [
                BoxShadow(
                  color: page.color.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Icon(page.icon, color: Colors.white, size: size * 0.22),
          ),
          // Chip nổi
          Positioned(
            top: size * 0.12,
            left: 0,
            child: _FloatingChip(
              icon: page.chips[0].$1,
              label: page.chips[0].$2,
              color: page.color,
            ),
          ),
          Positioned(
            bottom: size * 0.12,
            right: 0,
            child: _FloatingChip(
              icon: page.chips[1].$1,
              label: page.chips[1].$2,
              color: page.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingChip extends StatelessWidget {
  const _FloatingChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
