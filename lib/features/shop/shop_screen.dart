import 'package:flutter/material.dart';

import '../../app/persian_digits.dart';
import '../../game/components/character_art.dart';
import '../../models/game_configuration.dart';
import '../../state/profile_state.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.profile});

  final ProfileState profile;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  bool _saving = false;

  Future<void> _update(Future<ShopResult> Function() action) async {
    if (_saving) return;
    setState(() => _saving = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _saving = false);
    final message = switch (result) {
      ShopResult.success => null,
      ShopResult.insufficientCoins => 'موجودی سکه کافی نیست.',
      ShopResult.saveFailed => 'ذخیره انجام نشد. دوباره تلاش کنید.',
      _ => 'این عمل برای این شخصیت در دسترس نیست.',
    };
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('فروشگاه شخصیت‌ها')),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: profile,
            builder: (context, child) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'موجودی سکه: ${persianDigits(profile.profile.coinBalance)}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final role in CharacterRole.values) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              role == CharacterRole.runner
                                  ? 'دونده‌ها'
                                  : 'تعقیب‌کننده‌ها',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          for (final character in profile.characters)
                            if (character.role == role)
                              _characterCard(character),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _characterCard(CharacterDefinition character) {
    final profile = widget.profile;
    final unlocked = profile.isUnlocked(character);
    final selected =
        profile.selectedCharacter(character.role).id == character.id;
    return Card(
      child: ListTile(
        leading: CustomPaint(
          size: const Size(44, 44),
          painter: _CharacterPreview(Color(character.shirtColor)),
        ),
        title: Text(character.name),
        subtitle: Text(
          '${character.price == 0 ? 'رایگان' : 'قیمت: ${persianDigits(character.price)} سکه'}\n'
          '${selected
              ? 'انتخاب‌شده'
              : unlocked
              ? 'بازشده'
              : 'قفل‌شده'}',
        ),
        trailing: selected
            ? const Icon(Icons.check_circle)
            : FilledButton(
                onPressed: _saving
                    ? null
                    : () => _update(
                        () => unlocked
                            ? profile.selectCharacter(
                                character.role,
                                character.id,
                              )
                            : profile.purchaseCharacter(character.id),
                      ),
                child: Text(unlocked ? 'انتخاب' : 'خرید'),
              ),
      ),
    );
  }
}

class _CharacterPreview extends CustomPainter {
  const _CharacterPreview(this.shirtColor);

  final Color shirtColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height * .93);
    canvas.scale(size.height * .8);
    drawCharacter(canvas, shirtColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CharacterPreview oldDelegate) =>
      shirtColor != oldDelegate.shirtColor;
}
