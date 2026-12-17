import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection.dart';
import '../../home/presentation/widgets/movie_card.dart';
import '../data/my_list_store.dart';

class MyListPage extends StatefulWidget {
  const MyListPage({super.key});
  @override
  State<MyListPage> createState() => _MyListPageState();
}

class _MyListPageState extends State<MyListPage> {
  @override
  Widget build(BuildContext context) {
    final posts = sl<MyListStore>().all();
    if (posts.isEmpty) {
      return const Center(child: Text('Your list is empty'));
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 132, 20, 120),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8, childAspectRatio: 2 / 3),
      itemCount: posts.length,
      itemBuilder: (_, i) => MovieCard(
        post: posts[i],
        width: double.infinity,
        onTap: () => context.push('/details/${posts[i].idInt}', extra: posts[i]),
      ),
    );
  }
}
