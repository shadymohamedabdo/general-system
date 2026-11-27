import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../constants/app_config.dart';
import '../constants/constants.dart';
import '../controllers/sales_controller.dart';
import '../models/cart_item.dart';

class AddSaleScreen extends GetView<SalesController> {
  final Map<String, dynamic> currentUser;
  const AddSaleScreen({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage(AppConfig.salePageBg),
                fit: BoxFit.cover,
              ),
            ),
          ),
          Container(color: Colors.black.withValues(alpha: 0.6)),
          Positioned(
            top: 50,
            left: 16,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
              onPressed: () => Get.back(),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: 600,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Form(
                  key: controller.formKey,
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.brown),
                      );
                    }
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildTableSelector(context),
                        const SizedBox(height: 16),
                        _buildCategoryDropdown(),
                        if (controller.selectedCategory.value != null) ...[
                          const SizedBox(height: 16),
                          _buildSearchBar(),
                          const SizedBox(height: 12),
                          _buildProductDropdown(),
                          const SizedBox(height: 16),
                          _buildQuantitySection(),
                          const SizedBox(height: 12),
                          _buildNotesSection(),
                          const SizedBox(height: 16),
                          _buildPriceCard(),
                          const SizedBox(height: 16),
                          _buildCartSection(),
                          const SizedBox(height: 20),
                          _buildActionButtons(),
                        ],
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() => Column(
    children: [
      const Icon(Icons.shopping_basket_outlined, size: 48, color: Colors.brown),
      const SizedBox(height: 8),
      const Text('نقطة البيع والترابيزات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      Text('الموظف الحالي: ${currentUser['name']}', style: const TextStyle(color: Colors.grey)),
    ],
  );

  Widget _buildTableSelector(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: controller.currentTableNumber.value == null
            ? Colors.orange.shade50
            : Colors.brown.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: controller.currentTableNumber.value == null
              ? Colors.orange.shade300
              : Colors.brown.shade300,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                controller.currentTableNumber.value == null
                    ? Icons.takeout_dining
                    : Icons.table_restaurant,
                color: controller.currentTableNumber.value == null
                    ? Colors.orange.shade800
                    : Colors.brown.shade800,
              ),
              const SizedBox(width: 8),
              Text(
                controller.currentTableNumber.value == null
                    ? 'الطلب حالياً: تيك أواي / سفري'
                    : 'الطلب لـ: ترابيزة ${controller.currentTableNumber.value}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: controller.currentTableNumber.value == null
                      ? Colors.orange.shade900
                      : Colors.brown.shade900,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () {
              controller.loadBusyTables();
              _showTableSelectionDialog(context);
            },
            icon: const Icon(Icons.grid_view_rounded, size: 18, color: Colors.white),
            label: Text(
              controller.currentTableNumber.value == null ? 'تحديد ترابيزة' : 'تغيير الترابيزة',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown[700],
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  void _showTableSelectionDialog(BuildContext context) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(20),
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('اختر الترابيزة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Get.back()),
                ],
              ),
              const Divider(),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
                leading: const Icon(Icons.takeout_dining, color: Colors.orange),
                title: const Text('تيك أواي / سفري (بدون ترابيزة)', style: TextStyle(fontWeight: FontWeight.bold)),
                trailing: controller.currentTableNumber.value == null
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
                onTap: () {
                  controller.selectTable(null);
                  Get.back();
                },
              ),
              const SizedBox(height: 15),
              SizedBox(
                height: 300,
                child: GridView.builder(
                  shrinkWrap: true,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: 30,
                  itemBuilder: (context, index) {
                    final tableNum = index + 1;

                    return Obx(() {
                      final isBusy = controller.busyTableNumbers.contains(tableNum);
                      final isSelected = controller.currentTableNumber.value == tableNum;
                      final Color tableColor = isBusy ? Colors.red.shade700 : Colors.green.shade700;

                      return InkWell(
                        onTap: () {
                          controller.selectTable(tableNum);
                          Get.back();
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.brown : tableColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? Colors.brown : tableColor,
                              width: isSelected ? 2.5 : 1.5,
                            ),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.table_restaurant,
                                  color: isSelected ? Colors.white : tableColor,
                                  size: 22,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$tableNum',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? Colors.white : tableColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    });
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryDropdown() {
    return Obx(() {
      return DropdownButtonFormField<String>(
        value: controller.selectedCategory.value,
        decoration: InputDecoration(
          labelText: 'نوع الصنف / الفئة',
          prefixIcon: const Icon(Icons.category_outlined, color: Colors.brown),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
        ),
        items: controller.categories.map((category) {
          return DropdownMenuItem<String>(
            value: category,
            child: Text(category),
          );
        }).toList(),
        onChanged: (val) => controller.onCategoryChanged(val),
      );
    });
  }

  Widget _buildSearchBar() => TextFormField(
    decoration: InputDecoration(
      hintText: '🔍 ابحث عن منتج هنا...',
      prefixIcon: const Icon(Icons.search, color: Colors.brown),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(25),
        borderSide: BorderSide(color: Colors.brown.shade200),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    ),
    onChanged: (value) => controller.searchQuery.value = value,
  );

  Widget _buildProductDropdown() {
    if (controller.availableProducts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(8.0),
          child: Text('لا توجد منتجات متوفرة أو مطابقة للبحث', style: TextStyle(color: Colors.red)),
        ),
      );
    }

    final currentValue = controller.selectedProductId.value;
    final hasValidValue = controller.availableProducts.any((p) => p.id == currentValue);

    return DropdownButtonFormField<int>(
      value: hasValidValue ? currentValue : null,
      decoration: InputDecoration(
        labelText: 'المنتج المتاح',
        prefixIcon: const Icon(Icons.inventory_2_outlined, color: Colors.brown),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      ),
      items: controller.availableProducts.map((p) {
        double? remaining = controller.productRemainingMap[p.id];

        String stockText = (remaining == null)
            ? 'رصيد مفتوح'
            : (remaining <= 0 ? 'نفد من المخزن' : '${remaining.toStringAsFixed(0)} متاح');

        Color textColor = (remaining != null && remaining <= 0) ? Colors.red : Colors.blueGrey;

        return DropdownMenuItem<int>(
          value: p.id,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(p.name),
              Text(stockText, style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.bold)),
            ],
          ),
        );
      }).toList(),
      onChanged: (v) => controller.updateProduct(v),
    );
  }

  Widget _buildQuantitySection() {
    final isCoffee = controller.selectedCategory.value == 'بن';
    if (isCoffee) {
      return Column(
        children: [
          DropdownButtonFormField<double>(
            initialValue: [0.125, 0.25, 0.5, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0].contains(controller.quantity.value)
                ? controller.quantity.value
                : null,
            decoration: const InputDecoration(labelText: 'أوزان جاهزة', border: OutlineInputBorder()),
            items: [
              const DropdownMenuItem(value: 0.125, child: Text('ثمن كيلو')),
              const DropdownMenuItem(value: 0.25, child: Text('ربع كيلو')),
              const DropdownMenuItem(value: 0.5, child: Text('نصف كيلو')),
              ...List.generate(10, (index) {
                final kiloValue = index + 1;
                return DropdownMenuItem(
                  value: kiloValue.toDouble(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('كيلو'),
                      const SizedBox(width: 6),
                      Text('$kiloValue'),
                    ],
                  ),
                );
              }),
            ],
            onChanged: (v) {
              if (v != null) {
                controller.quantity.value = v;
                controller.amount.value = null;
                controller.amountCtrl.clear();
              }
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: controller.amountCtrl,
            decoration: const InputDecoration(labelText: 'أو ادخل مبلغ محدد (ج.م)', border: OutlineInputBorder()),
            keyboardType: TextInputType.number,
            onChanged: controller.updateAmountAndWeight,
          ),
          Obx(() => controller.computedWeight.value > 0
              ? Text('الوزن المحسوب: ${controller.computedWeight.value.toStringAsFixed(3)} كجم', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
              : const SizedBox()),
        ],
      );
    }
    return TextFormField(
      controller: controller.qtyCtrl,
      decoration: const InputDecoration(labelText: 'الكمية', border: OutlineInputBorder()),
      keyboardType: TextInputType.number,
      onChanged: (v) => controller.quantity.value = double.tryParse(v) ?? 1.0,
    );
  }

  Widget _buildNotesSection() {
    final cat = controller.selectedCategory.value?.trim().toLowerCase() ?? '';
    final prodName = controller.products
        .firstWhereOrNull((p) => p.id == controller.selectedProductId.value)
        ?.name.toLowerCase() ?? '';

    final isDrink = cat.contains('مشروب') || cat.contains('عصير') || cat.contains('بن');
    final isIceCream = cat.contains('ايس') || prodName.contains('ايس') || prodName.contains('جيلاتي');

    if (!isDrink && !isIceCream) return const SizedBox.shrink();

    final drinkChips = ["سادة", "مظبوط", "زيادة", "مانو", "معلقة", "معلقتين", "بدون سكر"];
    final iceCreamChips = ["مانجا", "حليب / فانيليا", "ميكس", "شيكولاتة", "فراولة", "لوتس", "أوريو"];
    final activeChips = isIceCream ? iceCreamChips : drinkChips;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.brown.shade50.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.brown.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(isIceCream ? Icons.icecream_outlined : Icons.coffee_outlined, size: 18, color: Colors.brown.shade800),
              const SizedBox(width: 6),
              Text(
                isIceCream ? "اختر النكهة / الطعم (اختياري):" : "ملاحظة السكر / التحضير (اختياري):",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.brown.shade900),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: activeChips.map((chip) {
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ActionChip(
                    label: Text(chip, style: const TextStyle(fontSize: 12)),
                    backgroundColor: Colors.white,
                    side: BorderSide(color: Colors.brown.shade300),
                    onPressed: () {
                      if (controller.notesCtrl.text.isEmpty) {
                        controller.notesCtrl.text = chip;
                      } else {
                        controller.notesCtrl.text = "${controller.notesCtrl.text} - $chip";
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: controller.notesCtrl,
            decoration: InputDecoration(
              hintText: isIceCream ? 'مثال: مانجا على شيكولاتة...' : 'اكتب ملاحظة خاصة بالسكر أو التجهيز...',
              hintStyle: const TextStyle(fontSize: 12, color: Colors.grey),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () => controller.notesCtrl.clear(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.green[700], borderRadius: BorderRadius.circular(15)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('إجمالي الصنف الحالي:', style: TextStyle(color: Colors.white, fontSize: 16)),
        Obx(() => Text('${controller.currentTotal.toStringAsFixed(2)} ج.م', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold))),
      ],
    ),
  );

  Widget _buildCartSection() {
    return Obx(() {
      final tableNum = controller.currentTableNumber.value;
      final savedOrders = controller.currentTableOrders;
      final cartItems = controller.cartItems;

      if (cartItems.isEmpty && savedOrders.isEmpty) return const SizedBox.shrink();

      double savedTotal = savedOrders.fold(0.0, (sum, item) => sum + ((item['total_price'] ?? 0) as num).toDouble());
      double totalAll = controller.orderTotal + savedTotal;

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (tableNum != null && savedOrders.isNotEmpty) ...[
              Text('📌 الأصناف المسجلة على ترابيزة ($tableNum):', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
              const SizedBox(height: 6),
              ...savedOrders.map((order) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(order['product_name'] ?? ''),
                subtitle: Text('${order['quantity']} × ${order['unit_price']} ج.م'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${order['total_price']} ج.م', style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                      tooltip: 'حذف من الترابيزة',
                      onPressed: () {
                        if (order['id'] != null) {
                          controller.removeSavedTableOrderItem(order['id'], tableNum);
                        }
                      },
                    ),
                  ],
                ),
              )),
              const Divider(),
            ],
            if (cartItems.isNotEmpty) ...[
              const Text('📋 أصناف جديدة قيد الإضافة:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
              const SizedBox(height: 6),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cartItems.length,
                itemBuilder: (context, index) {
                  final item = cartItems[index];
                  final noteText = (item.notes != null && item.notes!.isNotEmpty) ? " (${item.notes})" : "";

                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text("${item.productName}$noteText"),
                    subtitle: Text('${item.quantity.toStringAsFixed(2)} × ${item.unitPrice.toStringAsFixed(2)} ج.م'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${item.total.toStringAsFixed(2)} ج.م'),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                          onPressed: () => controller.removeCartItem(index),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const Divider(),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('السعر النهائي للترابيزة:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('${totalAll.toStringAsFixed(2)} ج.م', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 20)),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildActionButtons() {
    final tableNum = controller.currentTableNumber.value;

    return Column(
      children: [
        Row(
          children: [
            Obx(() => Badge(
              label: Text('${controller.cartItems.length}'),
              isLabelVisible: controller.cartItems.isNotEmpty,
              child: IconButton(
                icon: const Icon(Icons.add_shopping_cart, color: Colors.brown, size: 32),
                onPressed: controller.addToCart,
                tooltip: 'إضافة الصنف الحالي للطلب',
              ),
            )),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: controller.isSaving.value
                    ? null
                    : () async {
                  if (controller.cartItems.isEmpty && controller.selectedProductId.value != null) {
                    controller.addToCart();
                  }

                  if (controller.cartItems.isNotEmpty) {
                    List<CartItem> itemsToPrint = List.from(controller.cartItems);
                    double total = controller.orderTotal;
                    bool isNewTableSession = tableNum != null && controller.currentTableOrders.isEmpty;

                    bool success = await controller.saveCartOrAddToTable(currentUser['id']);

                    if (success) {
                      await controller.loadBusyTables();
                      int orderNumber = await _getOrderNumber(tableNum, isNewTableSession: isNewTableSession);
                      await _printInvoice(
                        itemsToPrint,
                        total,
                        orderNumber: orderNumber,
                        copyCount: 1,
                        isKitchenCopyOnly: true,
                      );
                    }
                  } else {
                    AppSnackbar.warning("لا توجد منتجات للحفظ والطباعة");
                  }
                },
                icon: const Icon(Icons.save, color: Colors.white),
                label: Text(
                  tableNum == null ? 'حفظ الطلب 💾' : 'حفظ للترابيزة 🍽️',
                  style: const TextStyle(color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey[700]),
              ),
            ),
            const SizedBox(width: 8),
            if (tableNum != null) ...[
              IconButton(
                icon: const Icon(Icons.soup_kitchen, color: Colors.orange, size: 30),
                tooltip: 'إرسال للمطبخ',
                onPressed: () async {
                  await controller.dbHelper.markOrdersAsSentToKitchen(tableNum);
                  AppSnackbar.success("تم إرسال الطلبات للمطبخ 👨‍🍳");
                },
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: controller.isSaving.value
                ? null
                : () async {
              List<CartItem> allItemsToPrint = List.from(controller.cartItems);

              for (var o in controller.currentTableOrders) {
                allItemsToPrint.add(CartItem(
                  productId: o['product_id'] ?? 0,
                  productName: o['product_name'] ?? '',
                  category: o['category'] ?? 'عام',
                  unitPrice: ((o['unit_price'] ?? 0) as num).toDouble(),
                  quantity: ((o['quantity'] ?? 1) as num).toDouble(),
                  total: ((o['total_price'] ?? 0) as num).toDouble(),
                ));
              }

              if (allItemsToPrint.isEmpty && controller.selectedProductId.value != null) {
                controller.addToCart();
                allItemsToPrint = List.from(controller.cartItems);
              }

              if (allItemsToPrint.isNotEmpty) {
                double totalAmount = allItemsToPrint.fold(0.0, (sum, item) => sum + item.total);
                bool isNewTableSession = tableNum != null && controller.currentTableOrders.isEmpty;

                if (controller.cartItems.isNotEmpty) {
                  await controller.saveCartOrAddToTable(currentUser['id']);
                }

                int orderNumber = await _getOrderNumber(tableNum, isNewTableSession: isNewTableSession);

                await _printInvoice(
                  allItemsToPrint,
                  totalAmount,
                  orderNumber: orderNumber,
                  copyCount: 2,
                  isKitchenCopyOnly: false,
                );

                if (tableNum != null) {
                  await controller.checkoutAndGetTableOrders(tableNum, currentUser['id']);
                  await _clearTableOrderNumber(tableNum);
                  await controller.loadBusyTables();
                } else {
                  controller.cartItems.clear();
                }
              } else {
                AppSnackbar.warning("لا توجد أصناف لتقفيل الحساب والطباعة");
              }
            },
            icon: const Icon(Icons.print_rounded, color: Colors.white, size: 24),
            label: Text(
              tableNum != null ? 'تفعيل السعر النهائي وتقفيل الحساب + طباعة 🖨️' : 'تفعيل السعر النهائي وطباعة 🖨️',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade800),
          ),
        ),
      ],
    );
  }

  // 🔢 توليد رقم أوردر تسلسلي (1، 2، 3...) لكل وردية
  Future<int> _getOrderNumber(int? tableNum, {bool isNewTableSession = false}) async {
    final db = await controller.dbHelper.database;

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shift_order_counters (
        shift_id INTEGER PRIMARY KEY,
        last_order_number INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS table_order_numbers (
        table_number INTEGER PRIMARY KEY,
        order_number INTEGER NOT NULL
      )
    ''');

    if (tableNum != null && !isNewTableSession) {
      final existing = await db.query(
        'table_order_numbers',
        where: 'table_number = ?',
        whereArgs: [tableNum],
      );
      if (existing.isNotEmpty) {
        return (existing.first['order_number'] as num).toInt();
      }
    }

    int shiftId = await controller.dbHelper.getOpenShiftId() ?? 0;

    final rows = await db.query(
      'shift_order_counters',
      where: 'shift_id = ?',
      whereArgs: [shiftId],
    );

    int nextNumber = 1;
    if (rows.isNotEmpty) {
      nextNumber = ((rows.first['last_order_number'] as num?)?.toInt() ?? 0) + 1;
      await db.update(
        'shift_order_counters',
        {'last_order_number': nextNumber},
        where: 'shift_id = ?',
        whereArgs: [shiftId],
      );
    } else {
      await db.insert('shift_order_counters', {
        'shift_id': shiftId,
        'last_order_number': nextNumber,
      });
    }

    if (tableNum != null) {
      await db.insert(
        'table_order_numbers',
        {'table_number': tableNum, 'order_number': nextNumber},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    return nextNumber;
  }

  Future<void> _clearTableOrderNumber(int tableNum) async {
    final db = await controller.dbHelper.database;
    await db.delete(
      'table_order_numbers',
      where: 'table_number = ?',
      whereArgs: [tableNum],
    );
  }

  Future<void> _printInvoice(
      List<CartItem> items,
      double total, {
        required int orderNumber,
        required int copyCount,
        bool isKitchenCopyOnly = false,
      }) async {
    final pdf = pw.Document();

    final fontData = await rootBundle.load("assets/fonts/Cairo-Regular.ttf");
    final arabicFont = pw.Font.ttf(fontData);

    final now = DateTime.now().toLocal();
    final dateStr = DateFormat('yyyy-MM-dd').format(now);
    final timeStr = DateFormat('HH:mm').format(now);

    const customRoll80 = PdfPageFormat(
      72 * PdfPageFormat.mm,
      double.infinity,
      marginTop: 0,
      marginBottom: 0,
      marginLeft: 0,
      marginRight: 0,
    );

    final baseTableHeader = controller.currentTableNumber.value != null
        ? 'طلب ترابيزة: ${controller.currentTableNumber.value}'
        : 'فاتورة مبيعات (سفري)';

    for (int copy = 0; copy < copyCount; copy++) {
      String copyLabel = "";
      if (isKitchenCopyOnly) {
        copyLabel = "(نسخة التجهيز / المطبخ)";
      } else {
        copyLabel = (copy == 0) ? "(نسخة العميل)" : "(نسخة التجهيز / المطبخ)";
      }

      pdf.addPage(
        pw.Page(
          pageFormat: customRoll80,
          build: (context) => pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 6 * PdfPageFormat.mm, vertical: 2 * PdfPageFormat.mm),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Center(
                    child: pw.Text(
                      'كافيه كراميل',
                      style: pw.TextStyle(font: arabicFont, fontSize: 14, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Center(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(width: 1.2),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text(
                        'رقم الأوردر: $orderNumber',
                        style: pw.TextStyle(font: arabicFont, fontSize: 14, fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Center(
                    child: pw.Text(
                      baseTableHeader,
                      style: pw.TextStyle(font: arabicFont, fontSize: 13, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.Center(
                    child: pw.Text(
                      copyLabel,
                      style: pw.TextStyle(font: arabicFont, fontSize: 11, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('التاريخ: $dateStr', style: pw.TextStyle(font: arabicFont, fontSize: 10)),
                  pw.Text('الوقت: $timeStr', style: pw.TextStyle(font: arabicFont, fontSize: 10)),
                  pw.Text('الكاشير: ${currentUser['name']}', style: pw.TextStyle(font: arabicFont, fontSize: 10)),
                  pw.Divider(thickness: 1),
                  ...items.map((item) {
                    final description = _formatItemDescription(item);
                    return pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 3),
                      child: pw.Text(
                        description,
                        style: pw.TextStyle(font: arabicFont, fontSize: 10, fontWeight: pw.FontWeight.bold),
                      ),
                    );
                  }),
                  pw.Divider(thickness: 1),
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text('السعر النهائي والإجمالي:', style: pw.TextStyle(font: arabicFont, fontWeight: pw.FontWeight.bold, fontSize: 11)),
                      pw.Text('${total.toStringAsFixed(0)} ج.م', style: pw.TextStyle(font: arabicFont, fontWeight: pw.FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                  pw.SizedBox(height: 15),
                  pw.Center(
                    child: pw.Text('شكراً لزيارتكم', style: pw.TextStyle(font: arabicFont, fontSize: 11)),
                  ),
                  pw.SizedBox(height: 25 * PdfPageFormat.mm),
                ],
              ),
            ),
          ),
        ),
      );
    }

    try {
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: 'receipt_${orderNumber}_${DateTime.now().millisecondsSinceEpoch}',
        format: customRoll80,
      );
      AppSnackbar.success("تمت الطباعة بنجاح (أوردر رقم $orderNumber)");
    } catch (e) {
      AppSnackbar.error("تأكد من توصيل الطابعة الحرارية وتعيينها كافتراضية");
    }
  }

  String _formatItemDescription(CartItem item) {
    final name = item.productName.replaceAll('بن', '').trim();
    final qty = item.quantity;
    final totalStr = item.total.toStringAsFixed(0);
    final noteSuffix = (item.notes != null && item.notes!.isNotEmpty) ? " (${item.notes})" : "";

    if (item.category == 'بن') {
      if ((qty - 0.125).abs() < 0.005) return "ثمن $name$noteSuffix = $totalStr ج";
      if ((qty - 0.25).abs() < 0.005) return "ربع $name$noteSuffix = $totalStr ج";
      if ((qty - 0.5).abs() < 0.005) return "نصف $name$noteSuffix = $totalStr ج";
      if ((qty - 1.0).abs() < 0.005) return "كيلو $name$noteSuffix = $totalStr ج";

      if (qty > 1.0) {
        if (qty % 1 == 0) {
          return "${qty.toInt()} كيلو $name$noteSuffix = $totalStr ج";
        }

        double fraction = qty - qty.floor();
        if ((fraction - 0.5).abs() < 0.005) {
          return "${qty.floor()} كيلو ونصف $name$noteSuffix = $totalStr ج";
        }
        if ((fraction - 0.25).abs() < 0.005) {
          return "${qty.floor()} كيلو وربع $name$noteSuffix = $totalStr ج";
        }
      }

      return "بـ $totalStr ج $name$noteSuffix";
    } else {
      final qtyStr = qty % 1 == 0 ? qty.toInt().toString() : qty.toStringAsFixed(1);
      return "$qtyStr $name$noteSuffix = $totalStr ج";
    }
  }
}