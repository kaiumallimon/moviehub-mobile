import 'package:flutter/cupertino.dart';
import '../theme/app_colors.dart';
/// App-wide loader. Always use this, never CircularProgressIndicator.
class AppLoader extends StatelessWidget {
  const AppLoader({super.key, this.radius = 16});
  final double radius;
  @override
  Widget build(BuildContext context) =>
      CupertinoActivityIndicator(radius: radius, color: AppColors.brand);
}
