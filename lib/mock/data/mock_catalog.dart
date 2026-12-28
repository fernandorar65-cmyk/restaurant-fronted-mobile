import '../../core/utils/json.dart';
import '../../core/utils/string.dart';
import 'mock_organization.dart';

typedef _Dish = ({
  String name,
  String description,
  double price,
  int minutes,
  String image,
  List<String> tags,
  List<String> allergens,
  List<String> ingredients,
});

Map<String, List<JsonMap>> catalogTables() {
  final categories = <JsonMap>[];
  final products = <JsonMap>[];

  for (final siteId in activeSiteIds) {
    for (final (index, MapEntry(key: name, value: dishes)) in _menuOf(siteId).entries.indexed) {
      final categoryId = '$siteId-cat-${index + 1}';
      categories.add({
        'id': categoryId,
        'restaurantId': siteId,
        'menuId': '$siteId-menu',
        'name': name,
        'description': '',
        'position': index + 1,
      });

      for (final (position, dish) in dishes.indexed) {
        products.add(_product(siteId, categoryId, position, dish));
      }
    }
  }

  return {
    'menus': [
      for (final siteId in activeSiteIds)
        {'id': '$siteId-menu', 'restaurantId': siteId, 'name': 'Carta principal', 'status': 'active'},
      {'id': 'sede-1-menu-verano', 'restaurantId': 'sede-1', 'name': 'Carta de verano', 'status': 'draft'},
    ],
    'menuCategories': categories,
    'menuProducts': products,
  };
}

String productIdOf(String siteId, String name) => '$siteId-${slugify(name)}';

JsonMap _product(String siteId, String categoryId, int position, _Dish dish) => {
      'id': productIdOf(siteId, dish.name),
      'restaurantId': siteId,
      'categoryId': categoryId,
      'name': dish.name,
      'description': dish.description,
      'price': dish.price,
      'imageUrl': dish.image,
      'isActive': true,
      'isAvailable': dish.name != _soldOut,
      'position': position,
      'tags': dish.tags,
      'allergens': dish.allergens,
      'ingredients': dish.ingredients,
      'portion': '1 persona',
      'presentation': '',
      'longDescription': '',
      'prepMinutes': dish.minutes,
      'searchText': normalizeSearch([dish.name, dish.description, ...dish.tags, ...dish.ingredients].join(' ')),
    };

/// Producto agotado, para ver ese estado en la carta.
const String _soldOut = 'Picarones';

Map<String, List<_Dish>> _menuOf(String siteId) => switch (siteId) {
      'sede-1' => {
          'Entradas': [_causa, _lecheDeTigre, _papaHuancaina],
          'Del mar': [_ceviche, _tiradito, _arrozConMariscos],
          'Criollos': [_lomoSaltado, _ajiDeGallina, _tacuTacu],
          'Postres': [_suspiro, _picarones],
          'Bebidas': [_chicha, _gaseosa, _piscoSour],
        },
      'sede-2' => {
          'Para empezar': [_anticuchos, _papaHuancaina],
          'A la brasa': [_polloBrasa, _lomoSaltado],
          'Postres': [_picarones, _mazamorra],
          'Bebidas': [_chicha, _gaseosa],
        },
      _ => {
          'Al wok': [_chaufa, _lomoSaltado],
          'Para compartir': [_tiradito, _causa],
          'Bebidas': [_gaseosa, _chicha],
        },
    };

_Dish _dish(
  String name,
  String description,
  double price,
  int minutes,
  String image, {
  List<String> tags = const [],
  List<String> allergens = const [],
  List<String> ingredients = const [],
}) =>
    (
      name: name,
      description: description,
      price: price,
      minutes: minutes,
      image: image,
      tags: tags,
      allergens: allergens,
      ingredients: ingredients,
    );

const String _thumbs = 'https://thumb.wikimedia.org/wikipedia/commons/thumb';
const String _originals = 'https://upload.wikimedia.org/wikipedia/commons';

final _Dish _causa = _dish('Causa limeña', 'Papa amarilla prensada, ají amarillo, pollo y palta.', 24, 8,
    '$_thumbs/1/1f/Causa_Rellena.jpg/500px-Causa_Rellena.jpg',
    allergens: ['Huevo'], ingredients: ['Papa amarilla', 'Ají amarillo', 'Pollo', 'Palta', 'Mayonesa']);

final _Dish _lecheDeTigre = _dish('Leche de tigre', 'Jugo de ceviche con trozos de pescado y canchita.', 22, 6,
    '$_thumbs/c/c4/Leche_de_tigre.JPG/500px-Leche_de_tigre.JPG',
    tags: ['Picante'], allergens: ['Pescado'], ingredients: ['Pescado', 'Limón', 'Ají limo', 'Canchita']);

final _Dish _papaHuancaina = _dish('Papa a la huancaína', 'Papa sancochada con crema de ají amarillo y queso.', 19, 6,
    '$_thumbs/3/3c/Papa_huancaina.jpg/500px-Papa_huancaina.jpg',
    tags: ['Vegetariano'], allergens: ['Lácteos', 'Huevo'], ingredients: ['Papa', 'Ají amarillo', 'Queso fresco', 'Leche']);

final _Dish _ceviche = _dish('Ceviche clásico', 'Pescado del día en limón, cebolla roja, camote y choclo.', 42, 12,
    '$_thumbs/2/27/Ceviche_at_Peru.jpg/500px-Ceviche_at_Peru.jpg',
    tags: ['Más pedido'], allergens: ['Pescado'], ingredients: ['Pescado del día', 'Limón', 'Cebolla roja', 'Camote', 'Choclo']);

final _Dish _tiradito = _dish('Tiradito al ají amarillo', 'Láminas de pescado con crema de ají amarillo.', 39, 10,
    '$_thumbs/1/18/Tiradito.jpg/500px-Tiradito.jpg',
    allergens: ['Pescado'], ingredients: ['Pescado del día', 'Ají amarillo', 'Limón']);

final _Dish _arrozConMariscos = _dish('Arroz con mariscos', 'Arroz al wok con mariscos, ají panca y parmesano.', 48, 20,
    '$_thumbs/f/f5/Arroz_con_mariscos.jpg/500px-Arroz_con_mariscos.jpg',
    tags: ['Más pedido'], allergens: ['Marisco', 'Lácteos'], ingredients: ['Arroz', 'Langostinos', 'Calamar', 'Conchas', 'Ají panca']);

final _Dish _lomoSaltado = _dish('Lomo saltado', 'Lomo fino al wok con cebolla, tomate, papas fritas y arroz.', 46, 15,
    '$_thumbs/c/ca/Lomo-saltado-perudelights.jpg/500px-Lomo-saltado-perudelights.jpg',
    tags: ['Más pedido'], allergens: ['Soja'], ingredients: ['Lomo fino', 'Cebolla', 'Tomate', 'Papas fritas', 'Sillao', 'Arroz']);

final _Dish _ajiDeGallina = _dish('Ají de gallina', 'Gallina deshilachada en crema de ají amarillo, con arroz.', 36, 14,
    '$_thumbs/4/44/Aj%C3%AD_de_gallina_-_Tradicional.jpg/500px-Aj%C3%AD_de_gallina_-_Tradicional.jpg',
    allergens: ['Gluten', 'Lácteos', 'Frutos secos'], ingredients: ['Gallina', 'Ají amarillo', 'Pan', 'Leche', 'Pecanas']);

final _Dish _tacuTacu = _dish('Tacu tacu', 'Frejoles y arroz dorados a la plancha.', 34, 16,
    '$_thumbs/9/94/Tacu_Tacu.jpg/500px-Tacu_Tacu.jpg', ingredients: ['Frejol canario', 'Arroz', 'Ají amarillo']);

final _Dish _suspiro = _dish('Suspiro a la limeña', 'Manjar blanco con merengue al oporto.', 18, 4,
    '$_thumbs/e/ed/Suspiro_lime%C3%B1o.jpg/500px-Suspiro_lime%C3%B1o.jpg',
    allergens: ['Lácteos', 'Huevo'], ingredients: ['Leche', 'Yema', 'Merengue', 'Canela']);

final _Dish _picarones = _dish(_soldOut, 'Aros de zapallo y camote con miel de chancaca.', 16, 10,
    '$_originals/e/ea/Picarones.jpg', allergens: ['Gluten'], ingredients: ['Zapallo', 'Camote', 'Harina', 'Chancaca']);

final _Dish _mazamorra = _dish('Mazamorra morada', 'Postre tibio de maíz morado y frutas.', 14, 4,
    '$_originals/d/d6/Mazamorra_morada_peruana.jpg', tags: ['Vegano'], ingredients: ['Maíz morado', 'Piña', 'Guindones']);

final _Dish _chicha = _dish('Chicha morada', 'Maíz morado, piña, canela y limón. Vaso de 500 ml.', 10, 2,
    '$_thumbs/f/fa/Chicha_Morada_2017.jpg/500px-Chicha_Morada_2017.jpg', tags: ['Sin alcohol'], ingredients: ['Maíz morado', 'Piña', 'Limón']);

final _Dish _gaseosa = _dish('Gaseosa personal', 'Botella de 500 ml, bien helada.', 8, 1,
    '$_thumbs/5/5e/IncaKolaBottleGlass.jpg/500px-IncaKolaBottleGlass.jpg', tags: ['Sin alcohol']);

final _Dish _piscoSour = _dish('Pisco sour', 'Pisco quebranta, limón, jarabe y clara de huevo.', 28, 5,
    '$_thumbs/2/27/Pisco_sour_20100613b.JPG/500px-Pisco_sour_20100613b.JPG',
    allergens: ['Huevo'], ingredients: ['Pisco', 'Limón', 'Clara de huevo']);

final _Dish _anticuchos = _dish('Anticuchos', 'Brochetas de corazón a la parrilla con papa dorada.', 29, 12,
    '$_thumbs/c/c2/Anticuchos_de_la_Tia_Grima.jpg/500px-Anticuchos_de_la_Tia_Grima.jpg',
    tags: ['Más pedido'], ingredients: ['Corazón de res', 'Ají panca', 'Papa', 'Choclo']);

final _Dish _polloBrasa = _dish('Cuarto de pollo a la brasa', 'Con papas fritas, ensalada y cremas.', 27, 10,
    '$_thumbs/1/1e/Un_cuarto_de_Pollo_a_la_Brasa.JPG/500px-Un_cuarto_de_Pollo_a_la_Brasa.JPG',
    tags: ['Más pedido'], ingredients: ['Pollo', 'Papas fritas', 'Ensalada']);

final _Dish _chaufa = _dish('Arroz chaufa', 'Arroz al wok con pollo, huevo y cebolla china.', 28, 10,
    '$_thumbs/3/3e/Arroz_Chaufa_%282663617900%29.jpg/500px-Arroz_Chaufa_%282663617900%29.jpg',
    tags: ['Más pedido'], allergens: ['Huevo', 'Soja'], ingredients: ['Arroz', 'Pollo', 'Huevo', 'Cebolla china', 'Sillao']);
