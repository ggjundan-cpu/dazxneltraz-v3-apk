import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Logo WhatsApp real — FontAwesomeIcons.whatsapp (sama seperti azurmek)
class WhatsAppIcon extends StatelessWidget {
  final double size;
  final Color color;
  const WhatsAppIcon({
    super.key,
    this.size = 22,
    this.color = const Color(0xFF25D366),
  });

  @override
  Widget build(BuildContext context) {
    return FaIcon(
      FontAwesomeIcons.whatsapp,
      size: size,
      color: color,
    );
  }
}
