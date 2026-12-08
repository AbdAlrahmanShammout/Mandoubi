import 'package:flutter/material.dart';

/// Product image at a fixed phone size. A missing URL shows the washed platform mark.
class CatalogProductImage extends StatelessWidget {
  const CatalogProductImage({
    required this.imageUrl,
    required this.size,
    super.key,
  });

  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String? url = imageUrl;
    final bool hasUrl = url != null && url.isNotEmpty;
    return Container(
      width: size,
      height: size + 6,
      color: const Color(0xFFF7F8F7),
      alignment: Alignment.center,
      child: hasUrl
          ? Image.network(
              url,
              width: size,
              height: size + 6,
              fit: BoxFit.cover,
              errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                return _WashedMark(size: size);
              },
            )
          : _WashedMark(size: size),
    );
  }
}

class _WashedMark extends StatelessWidget {
  const _WashedMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Padding(
          padding: EdgeInsets.all(size * 0.16),
          child: Image.asset(
            'assets/brand/mandoubi_logo.png',
            fit: BoxFit.contain,
          ),
        ),
        const ColoredBox(color: Color(0x66FFFFFF)),
      ],
    );
  }
}
