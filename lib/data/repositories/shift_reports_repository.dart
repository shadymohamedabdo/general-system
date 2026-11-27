import '../database_helper.dart';

class ShiftReportRepository {
  final dbHelper = DatabaseHelper.instance;

  // 📌 جلب تقرير شيفت مع إضافة unit و category
  Future<List> getShiftReport(int shiftId) async {
    final db = await dbHelper.database;

    return await db.rawQuery('''
      SELECT s.id,
             u.name as employee_name,
             COALESCE(p.name, 'منتج غير محدد') as product_name,
             p.category as product_category,
             p.unit as product_unit,
             s.quantity as total_quantity,
             s.unit_price,
             COALESCE(s.total_amount, s.quantity * s.unit_price) as total_amount,
             s.status
      FROM sales s
      LEFT JOIN users u ON s.user_id = u.id
      LEFT JOIN products p ON s.product_id = p.id
      WHERE s.shift_id = ? AND (s.status IS NULL OR s.status != 'cancelled')
    ''', [shiftId]);
  }

  // 📌 إلغاء عملية بيع
  Future<void> cancelSale(int saleId) async {
    final db = await dbHelper.database;
    await db.update(
      'sales',
      {'status': 'cancelled'},
      where: 'id = ?',
      whereArgs: [saleId],
    );
  }

  // 📌 جلب ملخص تجميعي لكل الأصناف المباعة في الشيفت دون استثناء
  Future<List> getShiftProductsSummary(int shiftId) async {
    final db = await dbHelper.database;
    return await db.rawQuery('''
      SELECT 
        COALESCE(p.name, 'منتج غير محدد') AS product_name,
        SUM(s.quantity) AS total_quantity,
        SUM(COALESCE(s.total_amount, s.quantity * s.unit_price)) AS total_sales
      FROM sales s
      LEFT JOIN products p ON s.product_id = p.id
      WHERE s.shift_id = ? AND (s.status IS NULL OR s.status != 'cancelled')
      GROUP BY COALESCE(p.name, 'منتج #' || s.product_id)
      ORDER BY total_quantity DESC
    ''', [shiftId]);
  }
}