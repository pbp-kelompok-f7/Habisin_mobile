class RecipeDetail {
  const RecipeDetail({
    required this.cuisine,
    required this.calories,
    required this.amounts,
    required this.steps,
    this.imageAsset,
  });

  final String cuisine;
  final int calories;
  final Map<String, String> amounts;
  final List<String> steps;
  final String? imageAsset;
}

const sampleRecipeDetails = {
  'chicken-soup': RecipeDetail(
    cuisine: 'Indonesia',
    calories: 280,
    imageAsset: 'assets/meals/soup.png',
    amounts: {'ayam': '500 g', 'wortel': '2 buah', 'kentang': '3 buah'},
    steps: [
      'Didihkan 1,5 L air, masukkan ayam, lalu masak 15 menit. Buang buihnya.',
      'Masukkan kentang dan wortel potong dadu. Masak hingga empuk, sekitar 10 menit.',
      'Bumbui dengan garam dan merica, lalu sajikan selagi hangat.',
    ],
  ),
};
