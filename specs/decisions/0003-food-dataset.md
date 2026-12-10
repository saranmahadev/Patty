# 0003 Food dataset
Status: accepted (revisit if the owner supplies a licensed dataset).

The offline food database (`lib/data/seed/foods.dart`, 90 everyday foods per 100 g, with typical serving sizes) is compiled from commonly published reference values and is approximate. It exists so that logging works with no network and no licence-encumbered import. A test (`FOOD-1`) checks every food's calories against 4/4/9 kcal per gram of protein/carbohydrate/fat within 30%. Users can add custom foods; imports of a larger open dataset (for example USDA FoodData Central, public domain) can be added later as a seed without changing the schema.
