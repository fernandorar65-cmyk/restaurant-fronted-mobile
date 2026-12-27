import 'package:restaurant_fronted_mobile/modules/finance/types.dart';

Map<String, Object?> dailyJson(String date, {String site = '1', double revenue = 100, double food = 30, double labor = 20, double rent = 10}) => {
      'id': '$site-$date',
      'restaurantId': site,
      'date': date,
      'revenue': revenue,
      'orders': 10,
      'guests': 20,
      'foodCost': food,
      'laborCost': labor,
      'operatingCost': rent,
      'profit': revenue - food - labor - rent,
      'expenses': {'rent': rent},
      'byMethod': {'card': revenue * 0.75, 'cash': revenue * 0.25},
    };

DailyFinancial daily(String date, {String site = '1', double revenue = 100, double food = 30, double labor = 20, double rent = 10}) =>
    DailyFinancial.fromJson(dailyJson(date, site: site, revenue: revenue, food: food, labor: labor, rent: rent));
