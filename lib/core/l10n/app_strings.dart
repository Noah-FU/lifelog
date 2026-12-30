import 'package:intl/intl.dart';

import '../utils/money.dart';
import '../utils/price_stats.dart';
import '../utils/time_interval.dart';

enum AppLanguage { en, zh }

/// Typed, dependency-free localization for the V1.0 UI.
/// English matches PRD labels; Chinese is selectable in Settings (C-01).
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isZh => language == AppLanguage.zh;

  String get appTitle => isZh ? 'LifeLog 生活记录' : 'LifeLog';
  String get tabEvents => isZh ? '事件' : 'Events';
  String get tabShopping => isZh ? '购物' : 'Shopping';
  String get tabPrices => isZh ? '价格' : 'Prices';

  String get eventsTitle => isZh ? '事件记录' : 'Events';
  String get shoppingTitle => isZh ? '购物清单' : 'Shopping';
  String get pricesTitle => isZh ? '商品价格' : 'Prices';
  String get settingsTitle => isZh ? '设置' : 'Settings';

  String get noEventsYet => isZh ? '还没有事件' : 'No events yet';
  String get noEventsHint =>
      isZh ? '创建第一个事件，随时记录发生时间。' : 'Create your first event to start logging moments.';
  String get noListsYet => isZh ? '还没有购物清单' : 'No shopping lists yet';
  String get noListsHint =>
      isZh ? '创建一个清单，开始管理待购商品。' : 'Create a list to organize what you need to buy.';
  String get noProductsYet => isZh ? '还没有商品档案' : 'No products yet';
  String get noProductsHint =>
      isZh ? '添加商品，手动记录历史价格。' : 'Add a product to start tracking prices manually.';

  String get noRecordsYet => isZh ? '暂无记录' : 'No records yet';
  String get noRecordsHint =>
      isZh ? '点击下方按钮记录第一次发生。' : 'Use the button below to log the first occurrence.';
  String get recordNow => isZh ? '立即记录' : 'Record now';
  String get record => isZh ? '记录' : 'Record';
  String get lessThanAMinute => isZh ? '刚刚' : 'Just now';
  String minutesAgo(int n) => isZh ? '$n 分钟前' : '$n minutes ago';
  String hoursAgo(int n) => isZh ? '$n 小时前' : '$n hours ago';
  String daysAgo(int n) => isZh ? '$n 天前' : '$n days ago';

  // E-01 home
  String get newEvent => isZh ? '新建事件' : 'New event';
  String get moreActions => isZh ? '更多操作' : 'More actions';
  String get details => isZh ? '查看详情' : 'Details';
  String get edit => isZh ? '编辑' : 'Edit';
  String get lastRecord => isZh ? '最近记录' : 'Last record';
  String get recordSaved => isZh ? '已记录' : 'Recorded';
  String get todaySummary => isZh ? '今日记录' : 'records today';

  // E-02 event editor
  String get newEventTitle => isZh ? '新建事件' : 'New event';
  String get editEventTitle => isZh ? '编辑事件' : 'Edit event';
  String get eventNameLabel => isZh ? '事件名称' : 'Event name';
  String get eventNameRequired => isZh ? '请输入事件名称' : 'Please enter an event name';
  String get eventNameTooLong => isZh ? '最多 40 个字符' : 'At most 40 characters';
  String get iconLabel => isZh ? '图标' : 'Icon';
  String get colorLabel => isZh ? '颜色' : 'Color';
  String get descriptionLabel => isZh ? '描述' : 'Description';
  String get optional => isZh ? '选填' : 'Optional';
  String get create => isZh ? '创建' : 'Create';
  String get eventSaved => isZh ? '事件已保存' : 'Event saved';
  String get eventDeleted => isZh ? '事件已删除' : 'Event deleted';
  String get eventMissing => isZh ? '事件不存在' : 'Event not found';
  String get deleteEventTitle => isZh ? '删除事件？' : 'Delete event?';
  String get deleteEventMessage =>
      isZh ? '该事件的所有历史记录也会一并永久删除，且无法恢复。' : 'All of its history will be permanently deleted too. This cannot be undone.';

  // E-03 detail
  String get statsTitle => isZh ? '统计' : 'Statistics';
  String get todayLabel => isZh ? '今日' : 'Today';
  String get weekLabel => isZh ? '本周' : 'This week';
  String get monthLabel => isZh ? '本月' : 'This month';
  String get totalLabel => isZh ? '总计' : 'Total';
  String get averageIntervalLabel => isZh ? '平均间隔' : 'Average interval';
  String get notEnoughData => isZh ? '数据不足' : 'Not enough data';
  String get historyTitle => isZh ? '历史记录' : 'History';
  String get elapsedLabel => isZh ? '距上次' : 'Since last record';

  // E-04 record editor
  String get addRecordTitle => isZh ? '补录记录' : 'Add record';
  String get editRecordTitle => isZh ? '编辑记录' : 'Edit record';
  String get recordTimeLabel => isZh ? '发生时间' : 'Record time';
  String get noteLabel => isZh ? '备注' : 'Note';
  String get noteHint => isZh ? '本次记录备注（选填）' : 'Optional note for this record';
  String get futureTimeNotAllowed =>
      isZh ? '不能记录未来时间' : 'Future time is not allowed';
  String get recordSavedToast => isZh ? '记录已保存' : 'Record saved';
  String get recordDeleted => isZh ? '记录已删除' : 'Record deleted';
  String get recordMissing => isZh ? '记录不存在' : 'Record not found';
  String get deleteRecordTitle => isZh ? '删除记录？' : 'Delete record?';
  String get deleteRecordMessage =>
      isZh ? '该记录将被永久删除，统计与间隔会重新计算。' : 'This record will be permanently deleted. Stats and intervals are recalculated.';

  // S-01 Shopping home
  String get newList => isZh ? '新建清单' : 'New list';
  String get archivedLists => isZh ? '归档清单' : 'Archived';
  String get noArchivedLists => isZh ? '暂无归档清单' : 'No archived lists';
  String get noArchivedHint =>
      isZh ? '归档的清单会在这里保留，可随时恢复。' : 'Archived lists are kept here and can be restored.';
  String get activeLabel => isZh ? '进行中' : 'Active';
  String get archivedLabel => isZh ? '已归档' : 'Archived';
  String get updatedAt => isZh ? '更新于' : 'Updated';
  String get archive => isZh ? '归档' : 'Archive';
  String get restore => isZh ? '恢复' : 'Restore';
  String get listArchived => isZh ? '清单已归档' : 'List archived';
  String get listRestored => isZh ? '清单已恢复' : 'List restored';
  String get listDeleted => isZh ? '清单已删除' : 'List deleted';
  String get deleteListTitle => isZh ? '删除清单？' : 'Delete list?';
  String get deleteListMessage => isZh
      ? '清单内的商品记录会一并永久删除；独立的商品档案与价格历史不受影响。'
      : 'Items in this list are permanently deleted. Product profiles and price history are not affected.';

  // S-03 List editor
  String get newListTitle => isZh ? '新建清单' : 'New list';
  String get editListTitle => isZh ? '编辑清单' : 'Edit list';
  String get listNameLabel => isZh ? '清单名称' : 'List name';
  String get listNameRequired => isZh ? '请输入清单名称' : 'Please enter a list name';
  String get listNameTooLong => isZh ? '最多 60 个字符' : 'At most 60 characters';
  String get listSaved => isZh ? '清单已保存' : 'List saved';
  String get listMissing => isZh ? '清单不存在' : 'List not found';
  String get archivedReadOnly =>
      isZh ? '归档清单为只读，请先恢复为 Active 再修改。' : 'Archived lists are read-only. Restore first to edit.';
  String get restoreToEdit => isZh ? '恢复为 Active' : 'Restore to Active';

  // S-02 List detail
  String get progressLabel => isZh ? '完成进度' : 'Progress';
  String get doneCountLabel => isZh ? '已购买' : 'Bought';
  String get toBuyCountLabel => isZh ? '待购买' : 'To buy';
  String get totalItemsLabel => isZh ? '商品总数' : 'Total items';
  String get estimatedTotalLabel => isZh ? '预计总金额' : 'Estimated total';
  String get actualTotalLabel => isZh ? '实际总支出' : 'Actual spend';
  String get toBuySection => isZh ? '待购买' : 'To Buy';
  String get doneSection => isZh ? '已完成' : 'Done';
  String get noItemsYet => isZh ? '清单还是空的' : 'No items yet';
  String get noItemsHint =>
      isZh ? '添加第一件商品开始管理。' : 'Add the first item to get started.';
  String get addItem => isZh ? '添加商品' : 'Add item';
  String get allItemsDone => isZh ? '待购买清单已清空' : 'Nothing left to buy';
  String currencyMismatchHint(int n) => isZh
      ? '$n 件商品使用其他货币，未计入金额合计。'
      : '$n item(s) use another currency and are excluded from totals.';
  String get priceLinkTitle => isZh ? '同时添加到价格历史？' : 'Add to price history?';
  String get priceLinkMessage => isZh
      ? '将把实际单价同步到关联商品的价格历史；重复操作会更新已有记录。'
      : 'Sync the actual unit price to the linked product. Repeating this updates the existing record.';
  String get priceLinked => isZh ? '价格已同步' : 'Price synced';
  String get archivedBanner =>
      isZh ? '此清单已归档，仅可查看。' : 'This list is archived and read-only.';

  // S-04 Item editor
  String get newItemTitle => isZh ? '新增商品' : 'New item';
  String get editItemTitle => isZh ? '编辑商品' : 'Edit item';
  String get itemNameLabel => isZh ? '商品名称' : 'Item name';
  String get itemNameRequired => isZh ? '请输入商品名称' : 'Please enter an item name';
  String get productLinkLabel => isZh ? '关联商品档案' : 'Product link';
  String get noProductLink => isZh ? '不关联' : 'No product link';
  String get createProductOption =>
      isZh ? '从该商品新建档案' : 'Create product from this item';
  String get quantityLabel => isZh ? '数量' : 'Quantity';
  String get quantityInvalid => isZh ? '数量必须大于 0' : 'Quantity must be greater than 0';
  String get unitLabel => isZh ? '单位' : 'Unit';
  String get specificationLabel => isZh ? '规格' : 'Specification';
  String get estimatedPriceLabel => isZh ? '预计单价' : 'Estimated unit price';
  String get actualPriceLabel => isZh ? '实际单价' : 'Actual unit price';
  String get priceInvalid => isZh ? '请输入有效金额' : 'Enter a valid amount';
  String get itemSaved => isZh ? '商品已保存' : 'Item saved';
  String get itemDeleted => isZh ? '商品已删除' : 'Item deleted';
  String get itemMissing => isZh ? '商品不存在' : 'Item not found';
  String get deleteItemTitle => isZh ? '删除商品？' : 'Delete item?';
  String get deleteItemMessage =>
      isZh ? '该商品将从清单中永久删除。' : 'This item is permanently removed from the list.';
  String get syncPriceLabel => isZh ? '同步到价格历史' : 'Sync to price history';
  String get syncPriceHint => isZh
      ? '需要已关联商品档案、填写实际单价且状态为 Done。'
      : 'Requires a linked product, an actual price and Done status.';

  // P-01 Prices home
  String get addProduct => isZh ? '添加商品' : 'Add product';
  String get latestPriceLabel => isZh ? '最近价格' : 'Latest price';
  String get noPriceRecords => isZh ? '暂无价格记录' : 'No price records';

  // P-03 Product editor
  String get newProductTitle => isZh ? '新建商品' : 'New product';
  String get editProductTitle => isZh ? '编辑商品' : 'Edit product';
  String get productNameLabel => isZh ? '商品名称' : 'Product name';
  String get productNameRequired => isZh ? '请输入商品名称' : 'Please enter a product name';
  String get brandLabel => isZh ? '品牌' : 'Brand';
  String get categoryLabel => isZh ? '分类' : 'Category';
  String get defaultUnitLabel => isZh ? '默认单位' : 'Default unit';
  String get imageLabel => isZh ? '商品图片' : 'Product image';
  String get pickImage => isZh ? '选择图片' : 'Pick image';
  String get removeImage => isZh ? '移除图片' : 'Remove image';
  String get productSaved => isZh ? '商品已保存' : 'Product saved';
  String get productDeleted => isZh ? '商品已删除' : 'Product deleted';
  String get productMissing => isZh ? '商品不存在' : 'Product not found';
  String get deleteProductTitle => isZh ? '删除商品档案？' : 'Delete product?';
  String deleteProductMessage(int priceCount, int itemCount) => isZh
      ? '商品档案将不再显示；$priceCount 条价格历史保留，$itemCount 个购物清单引用保持原样，不会被删除或改写。'
      : 'The profile is hidden; $priceCount price record(s) and $itemCount shopping item reference(s) stay untouched.';

  // P-02 Product detail
  String get productInfoTitle => isZh ? '商品信息' : 'Product';
  String get priceStatsTitle => isZh ? '价格统计' : 'Price statistics';
  String get highestPriceLabel => isZh ? '最高价' : 'Highest';
  String get lowestPriceLabel => isZh ? '最低价' : 'Lowest';
  String get averagePriceLabel => isZh ? '平均价' : 'Average';
  String get priceChangeLabel => isZh ? '价格变化' : 'Price change';
  String get noChangeYet => isZh ? '至少两条记录后显示' : 'Needs 2+ records';
  String get priceChartTitle => isZh ? '价格走势图' : 'Price trend';
  String get priceHistoryTitle => isZh ? '价格历史' : 'Price history';
  String get addPriceRecord => isZh ? '添加价格记录' : 'Add price record';
  String get noPriceRecordsYet => isZh ? '暂无价格记录' : 'No price records yet';
  String get noPriceRecordsHint =>
      isZh ? '添加第一条价格记录，查看统计与走势图。' : 'Add the first price record to see statistics and the chart.';
  String get defaultSpecification => isZh ? '默认规格' : 'Default spec';
  String get specificationGroupLabel => isZh ? '规格分组' : 'Specification';
  String get chartNotEnoughData =>
      isZh ? '数据不足以绘制曲线，至少需要两条记录。' : 'Not enough data for a curve; at least two records are needed.';
  String get chartSinglePoint =>
      isZh ? '当前范围只有一条记录。' : 'Only one record in this range.';
  String priceCurrencyHint(int n) => isZh
      ? '$n 条记录使用其他货币，未计入统计与图表。'
      : '$n record(s) use another currency and are excluded from statistics and the chart.';
  String get range30Days => isZh ? '30 天' : '30 Days';
  String get range3Months => isZh ? '3 个月' : '3 Months';
  String get range6Months => isZh ? '6 个月' : '6 Months';
  String get range1Year => isZh ? '1 年' : '1 Year';
  String get rangeAll => isZh ? '全部' : 'All';
  String rangeLabel(PriceRange range) => switch (range) {
        PriceRange.days30 => range30Days,
        PriceRange.months3 => range3Months,
        PriceRange.months6 => range6Months,
        PriceRange.year1 => range1Year,
        PriceRange.all => rangeAll,
      };

  /// Explicit sign + arrow so color is never the only cue (PRD §11.3).
  String priceChangeText(int changeMinor, double? percent, String currency) {
    final amount = Money.formatMinor(changeMinor.abs(), currency);
    final sign = changeMinor > 0 ? '+' : changeMinor < 0 ? '-' : '';
    final arrow = changeMinor > 0 ? '↑' : changeMinor < 0 ? '↓' : '→';
    final pct = percent == null
        ? ''
        : ' (${percent >= 0 ? '+' : ''}${percent.toStringAsFixed(1)}%)';
    return '$arrow $sign$amount$pct';
  }

  // P-04 Price record editor
  String get newPriceRecordTitle => isZh ? '新增价格记录' : 'New price record';
  String get editPriceRecordTitle => isZh ? '编辑价格记录' : 'Edit price record';
  String get priceLabel => isZh ? '价格' : 'Price';
  String get priceRequired => isZh ? '请输入有效价格' : 'Enter a valid price';
  String get priceTooManyDecimals =>
      isZh ? '最多保留两位小数' : 'At most 2 decimal places';
  String get dateLabel => isZh ? '日期' : 'Date';
  String get storeLabel => isZh ? '商店 / 渠道' : 'Store';
  String get quantityOptional => isZh ? '数量（选填）' : 'Quantity (optional)';
  String get currencyLabel => isZh ? '货币' : 'Currency';
  String get futureDateNotAllowed =>
      isZh ? '不能记录未来日期' : 'Future dates are not allowed';
  String get priceRecordSaved => isZh ? '价格记录已保存' : 'Price record saved';
  String get priceRecordDeleted => isZh ? '价格记录已删除' : 'Price record deleted';
  String get priceRecordMissing => isZh ? '价格记录不存在' : 'Price record not found';
  String get deletePriceRecordTitle => isZh ? '删除价格记录？' : 'Delete price record?';
  String get deletePriceRecordMessage => isZh
      ? '该记录将被永久删除，统计与走势图会重新计算。'
      : 'This record is permanently deleted. Statistics and the chart are recalculated.';

  // Settings
  String get languageLabel => isZh ? '语言' : 'Language';
  String get english => isZh ? 'English' : 'English';
  String get chinese => isZh ? '中文' : 'Chinese';
  String get theme => isZh ? '主题' : 'Theme';
  String get themeSystem => isZh ? '跟随系统' : 'System';
  String get themeLight => isZh ? '浅色' : 'Light';
  String get themeDark => isZh ? '深色' : 'Dark';
  String get themeStyle => isZh ? '主题风格' : 'Theme style';
  String get themeStyleClassic => isZh ? '经典' : 'Classic';
  String get themeStyleWarm => isZh ? '暖橙' : 'Warm orange';
  String get currency => isZh ? '默认货币' : 'Default currency';
  String get storage => isZh ? '本地存储' : 'Local storage';
  String get storageOffline =>
      isZh ? '所有数据仅保存在本机，离线可用。' : 'All data stays on this device and works offline.';

  String get loadError => isZh ? '数据加载失败' : 'Could not load data';
  String get currencyHint =>
      isZh ? '修改默认货币不会自动换算历史金额。' : 'Changing currency does not convert existing amounts.';

  String get cancel => isZh ? '取消' : 'Cancel';
  String get confirm => isZh ? '确认' : 'Confirm';
  String get delete => isZh ? '删除' : 'Delete';
  String get save => isZh ? '保存' : 'Save';
  String get close => isZh ? '关闭' : 'Close';
  String get retry => isZh ? '重试' : 'Retry';

  String formatInterval(TimeInterval interval) => switch (interval.unit) {
        IntervalUnit.justNow => lessThanAMinute,
        IntervalUnit.minutes => minutesAgo(interval.value),
        IntervalUnit.hours => hoursAgo(interval.value),
        IntervalUnit.days => daysAgo(interval.value),
      };

  /// Human-readable duration for the average interval (PRD §4.4).
  String formatDuration(Duration duration) {
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    if (days > 0) {
      return isZh
          ? '$days 天${hours > 0 ? ' $hours 小时' : ''}'
          : '$days d${hours > 0 ? ' $hours h' : ''}';
    }
    if (hours > 0) {
      return isZh
          ? '$hours 小时${minutes > 0 ? ' $minutes 分钟' : ''}'
          : '$hours h${minutes > 0 ? ' $minutes min' : ''}';
    }
    if (minutes > 0) return isZh ? '$minutes 分钟' : '$minutes min';
    return lessThanAMinute;
  }

  /// Absolute instants are always displayed in the device's local timezone.
  String formatDateTime(DateTime time) =>
      DateFormat('yyyy-MM-dd HH:mm').format(time.toLocal());
}
