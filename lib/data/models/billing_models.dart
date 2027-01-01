class CompanySettings {
  const CompanySettings({
    this.companyName = 'Akshar Elektrotekniks',
    this.address =
        '5 Master Society 80 Feet Road Near Sorthiyawadi Circle, Rajkot, Gujarat, 360002',
    this.email = 'aksharelektrotekniks@gmail.com',
    this.phone = '',
    this.gstNo = '24AIXPM2868B1ZZ',
    this.stateName = 'GUJARAT',
    this.logoPath = '',
    this.stampPath = '',
    this.bankNameBranch = 'AXIS BANK AMIN MARG BRANCH',
    this.accountNo = '922020005561675',
    this.ifscCode = 'UTIB0003135',
    this.termsAndConditions =
        'Goods Once Sold Will Not Be Accepted Back.\n'
        'All Installation Charges Will Be Charged as Applicable\n'
        'Interest Will Be Charged After One Month.\n'
        'Subject to Rajkot Jurisdiction.\n'
        'E. & O. E.',
    this.invoicePrefix = '',
    this.nextInvoiceNo = 1,
    this.defaultCgstRate = 9.0,
    this.defaultSgstRate = 9.0,
    this.defaultMemoType = 'Cash/Debit Memo',
    this.defaultCopyLabel = 'Original/ Duplicate/ Triplicate',
    this.accentColorHex = 0xFF5B9BD5,
  });

  final String companyName;
  final String address;
  final String email;
  final String phone;
  final String gstNo;
  final String stateName;
  final String logoPath;
  final String stampPath;
  final String bankNameBranch;
  final String accountNo;
  final String ifscCode;
  final String termsAndConditions;
  final String invoicePrefix;
  final int nextInvoiceNo;
  final double defaultCgstRate;
  final double defaultSgstRate;
  final String defaultMemoType;
  final String defaultCopyLabel;
  final int accentColorHex;

  CompanySettings copyWith({
    String? companyName,
    String? address,
    String? email,
    String? phone,
    String? gstNo,
    String? stateName,
    String? logoPath,
    String? stampPath,
    String? bankNameBranch,
    String? accountNo,
    String? ifscCode,
    String? termsAndConditions,
    String? invoicePrefix,
    int? nextInvoiceNo,
    double? defaultCgstRate,
    double? defaultSgstRate,
    String? defaultMemoType,
    String? defaultCopyLabel,
    int? accentColorHex,
  }) {
    return CompanySettings(
      companyName: companyName ?? this.companyName,
      address: address ?? this.address,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      gstNo: gstNo ?? this.gstNo,
      stateName: stateName ?? this.stateName,
      logoPath: logoPath ?? this.logoPath,
      stampPath: stampPath ?? this.stampPath,
      bankNameBranch: bankNameBranch ?? this.bankNameBranch,
      accountNo: accountNo ?? this.accountNo,
      ifscCode: ifscCode ?? this.ifscCode,
      termsAndConditions: termsAndConditions ?? this.termsAndConditions,
      invoicePrefix: invoicePrefix ?? this.invoicePrefix,
      nextInvoiceNo: nextInvoiceNo ?? this.nextInvoiceNo,
      defaultCgstRate: defaultCgstRate ?? this.defaultCgstRate,
      defaultSgstRate: defaultSgstRate ?? this.defaultSgstRate,
      defaultMemoType: defaultMemoType ?? this.defaultMemoType,
      defaultCopyLabel: defaultCopyLabel ?? this.defaultCopyLabel,
      accentColorHex: accentColorHex ?? this.accentColorHex,
    );
  }

  Map<String, String> toSettingsMap() => {
        'company_name': companyName,
        'company_address': address,
        'company_email': email,
        'company_phone': phone,
        'company_gst_no': gstNo,
        'company_state': stateName,
        'company_logo_path': logoPath,
        'company_stamp_path': stampPath,
        'bank_name_branch': bankNameBranch,
        'bank_account_no': accountNo,
        'bank_ifsc_code': ifscCode,
        'terms_and_conditions': termsAndConditions,
        'invoice_prefix': invoicePrefix,
        'next_invoice_no': nextInvoiceNo.toString(),
        'default_cgst_rate': defaultCgstRate.toString(),
        'default_sgst_rate': defaultSgstRate.toString(),
        'default_memo_type': defaultMemoType,
        'default_copy_label': defaultCopyLabel,
        'accent_color_hex': accentColorHex.toString(),
      };

  factory CompanySettings.fromSettingsMap(Map<String, String> map) {
    const defaults = CompanySettings();
    return CompanySettings(
      companyName: map['company_name'] ?? defaults.companyName,
      address: map['company_address'] ?? defaults.address,
      email: map['company_email'] ?? defaults.email,
      phone: map['company_phone'] ?? defaults.phone,
      gstNo: map['company_gst_no'] ?? defaults.gstNo,
      stateName: map['company_state'] ?? defaults.stateName,
      logoPath: map['company_logo_path'] ?? defaults.logoPath,
      stampPath: map['company_stamp_path'] ?? defaults.stampPath,
      bankNameBranch: map['bank_name_branch'] ?? defaults.bankNameBranch,
      accountNo: map['bank_account_no'] ?? defaults.accountNo,
      ifscCode: map['bank_ifsc_code'] ?? defaults.ifscCode,
      termsAndConditions:
          map['terms_and_conditions'] ?? defaults.termsAndConditions,
      invoicePrefix: map['invoice_prefix'] ?? defaults.invoicePrefix,
      nextInvoiceNo:
          int.tryParse(map['next_invoice_no'] ?? '') ?? defaults.nextInvoiceNo,
      defaultCgstRate: double.tryParse(map['default_cgst_rate'] ?? '') ??
          defaults.defaultCgstRate,
      defaultSgstRate: double.tryParse(map['default_sgst_rate'] ?? '') ??
          defaults.defaultSgstRate,
      defaultMemoType: map['default_memo_type'] ?? defaults.defaultMemoType,
      defaultCopyLabel: map['default_copy_label'] ?? defaults.defaultCopyLabel,
      accentColorHex: int.tryParse(map['accent_color_hex'] ?? '') ??
          defaults.accentColorHex,
    );
  }
}

class Customer {
  const Customer({
    this.id,
    required this.name,
    this.address = '',
    this.district = '',
    this.state = 'GUJARAT',
    this.pincode = '',
    this.gstin = '',
    this.phone = '',
  });

  final int? id;
  final String name;
  final String address;
  final String district;
  final String state;
  final String pincode;
  final String gstin;
  final String phone;

  Customer copyWith({
    int? id,
    String? name,
    String? address,
    String? district,
    String? state,
    String? pincode,
    String? gstin,
    String? phone,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      district: district ?? this.district,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      gstin: gstin ?? this.gstin,
      phone: phone ?? this.phone,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'address': address,
        'district': district,
        'state': state,
        'pincode': pincode,
        'gstin': gstin,
        'phone': phone,
      };

  factory Customer.fromMap(Map<String, Object?> map) => Customer(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        address: (map['address'] as String?) ?? '',
        district: (map['district'] as String?) ?? '',
        state: (map['state'] as String?) ?? 'GUJARAT',
        pincode: (map['pincode'] as String?) ?? '',
        gstin: (map['gstin'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
      );
}

class ProductItem {
  const ProductItem({
    this.id,
    required this.name,
    this.hsnCode = '',
    this.rate = 0,
    this.cgstRate = 9,
    this.sgstRate = 9,
    this.unit = 'PCS',
  });

  final int? id;
  final String name;
  final String hsnCode;
  final double rate;
  final double cgstRate;
  final double sgstRate;
  final String unit;

  ProductItem copyWith({
    int? id,
    String? name,
    String? hsnCode,
    double? rate,
    double? cgstRate,
    double? sgstRate,
    String? unit,
  }) {
    return ProductItem(
      id: id ?? this.id,
      name: name ?? this.name,
      hsnCode: hsnCode ?? this.hsnCode,
      rate: rate ?? this.rate,
      cgstRate: cgstRate ?? this.cgstRate,
      sgstRate: sgstRate ?? this.sgstRate,
      unit: unit ?? this.unit,
    );
  }

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'hsn_code': hsnCode,
        'rate': rate,
        'cgst_rate': cgstRate,
        'sgst_rate': sgstRate,
        'unit': unit,
      };

  factory ProductItem.fromMap(Map<String, Object?> map) => ProductItem(
        id: map['id'] as int?,
        name: (map['name'] as String?) ?? '',
        hsnCode: (map['hsn_code'] as String?) ?? '',
        rate: ((map['rate'] as num?) ?? 0).toDouble(),
        cgstRate: ((map['cgst_rate'] as num?) ?? 9).toDouble(),
        sgstRate: ((map['sgst_rate'] as num?) ?? 9).toDouble(),
        unit: (map['unit'] as String?) ?? 'PCS',
      );
}

class InvoiceItem {
  const InvoiceItem({
    this.id,
    this.invoiceId,
    required this.srNo,
    required this.particulars,
    this.hsnCode = '',
    required this.qty,
    required this.rate,
    this.cgstRate = 9,
    this.sgstRate = 9,
  });

  final int? id;
  final int? invoiceId;
  final int srNo;
  final String particulars;
  final String hsnCode;
  final double qty;
  final double rate;
  final double cgstRate;
  final double sgstRate;

  double get taxableAmount => _round2(qty * rate);
  double get cgstAmount => _round2(taxableAmount * (cgstRate / 100.0));
  double get sgstAmount => _round2(taxableAmount * (sgstRate / 100.0));
  double get totalAmount => _round2(taxableAmount + cgstAmount + sgstAmount);

  static double _round2(double value) => (value * 100).roundToDouble() / 100;

  InvoiceItem copyWith({
    int? id,
    int? invoiceId,
    int? srNo,
    String? particulars,
    String? hsnCode,
    double? qty,
    double? rate,
    double? cgstRate,
    double? sgstRate,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      srNo: srNo ?? this.srNo,
      particulars: particulars ?? this.particulars,
      hsnCode: hsnCode ?? this.hsnCode,
      qty: qty ?? this.qty,
      rate: rate ?? this.rate,
      cgstRate: cgstRate ?? this.cgstRate,
      sgstRate: sgstRate ?? this.sgstRate,
    );
  }

  Map<String, Object?> toMap(int parentInvoiceId) => {
        if (id != null) 'id': id,
        'invoice_id': parentInvoiceId,
        'sr_no': srNo,
        'particulars': particulars,
        'hsn_code': hsnCode,
        'qty': qty,
        'rate': rate,
        'cgst_rate': cgstRate,
        'sgst_rate': sgstRate,
        'taxable_amount': taxableAmount,
        'cgst_amount': cgstAmount,
        'sgst_amount': sgstAmount,
        'total_amount': totalAmount,
      };

  factory InvoiceItem.fromMap(Map<String, Object?> map) => InvoiceItem(
        id: map['id'] as int?,
        invoiceId: map['invoice_id'] as int?,
        srNo: (map['sr_no'] as int?) ?? 1,
        particulars: (map['particulars'] as String?) ?? '',
        hsnCode: (map['hsn_code'] as String?) ?? '',
        qty: ((map['qty'] as num?) ?? 0).toDouble(),
        rate: ((map['rate'] as num?) ?? 0).toDouble(),
        cgstRate: ((map['cgst_rate'] as num?) ?? 9).toDouble(),
        sgstRate: ((map['sgst_rate'] as num?) ?? 9).toDouble(),
      );
}

class Invoice {
  const Invoice({
    this.id,
    required this.invoiceNo,
    required this.invoiceDate,
    this.memoType = 'Cash/Debit Memo',
    this.copyLabel = 'Original/ Duplicate/ Triplicate',
    this.customerId,
    required this.customerName,
    this.customerAddress = '',
    this.customerDistrict = '',
    this.customerState = '',
    this.customerGstin = '',
    this.challanNo = '',
    this.challanDate = '',
    this.orderNo = '',
    this.orderDate = '',
    this.transporterName = '',
    this.lrNo = '',
    this.lrDate = '',
    this.roundOff = 0,
    this.autoRoundOff = true,
    this.items = const [],
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String invoiceNo;
  final DateTime invoiceDate;
  final String memoType;
  final String copyLabel;
  final int? customerId;
  final String customerName;
  final String customerAddress;
  final String customerDistrict;
  final String customerState;
  final String customerGstin;
  final String challanNo;
  final String challanDate;
  final String orderNo;
  final String orderDate;
  final String transporterName;
  final String lrNo;
  final String lrDate;
  final double roundOff;
  final bool autoRoundOff;
  final List<InvoiceItem> items;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  double get subTotal => InvoiceItem._round2(
      items.fold(0.0, (sum, item) => sum + item.taxableAmount));
  double get cgstTotal => InvoiceItem._round2(
      items.fold(0.0, (sum, item) => sum + item.cgstAmount));
  double get sgstTotal => InvoiceItem._round2(
      items.fold(0.0, (sum, item) => sum + item.sgstAmount));
  double get rawTotal => InvoiceItem._round2(subTotal + cgstTotal + sgstTotal);

  double get effectiveRoundOff {
    if (!autoRoundOff) return roundOff;
    return InvoiceItem._round2(rawTotal.roundToDouble() - rawTotal);
  }

  double get grandTotal => InvoiceItem._round2(rawTotal + effectiveRoundOff);

  /// Returns a single CGST rate label if all items share the same rate, else null.
  double? get uniformCgstRate {
    if (items.isEmpty) return 9.0;
    final first = items.first.cgstRate;
    return items.every((e) => e.cgstRate == first) ? first : null;
  }

  double? get uniformSgstRate {
    if (items.isEmpty) return 9.0;
    final first = items.first.sgstRate;
    return items.every((e) => e.sgstRate == first) ? first : null;
  }

  Invoice copyWith({
    int? id,
    String? invoiceNo,
    DateTime? invoiceDate,
    String? memoType,
    String? copyLabel,
    int? customerId,
    String? customerName,
    String? customerAddress,
    String? customerDistrict,
    String? customerState,
    String? customerGstin,
    String? challanNo,
    String? challanDate,
    String? orderNo,
    String? orderDate,
    String? transporterName,
    String? lrNo,
    String? lrDate,
    double? roundOff,
    bool? autoRoundOff,
    List<InvoiceItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Invoice(
      id: id ?? this.id,
      invoiceNo: invoiceNo ?? this.invoiceNo,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      memoType: memoType ?? this.memoType,
      copyLabel: copyLabel ?? this.copyLabel,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerAddress: customerAddress ?? this.customerAddress,
      customerDistrict: customerDistrict ?? this.customerDistrict,
      customerState: customerState ?? this.customerState,
      customerGstin: customerGstin ?? this.customerGstin,
      challanNo: challanNo ?? this.challanNo,
      challanDate: challanDate ?? this.challanDate,
      orderNo: orderNo ?? this.orderNo,
      orderDate: orderDate ?? this.orderDate,
      transporterName: transporterName ?? this.transporterName,
      lrNo: lrNo ?? this.lrNo,
      lrDate: lrDate ?? this.lrDate,
      roundOff: roundOff ?? this.roundOff,
      autoRoundOff: autoRoundOff ?? this.autoRoundOff,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    final now = DateTime.now().toIso8601String();
    return {
      if (id != null) 'id': id,
      'invoice_no': invoiceNo,
      'invoice_date': invoiceDate.toIso8601String(),
      'memo_type': memoType,
      'copy_label': copyLabel,
      'customer_id': customerId,
      'customer_name': customerName,
      'customer_address': customerAddress,
      'customer_district': customerDistrict,
      'customer_state': customerState,
      'customer_gstin': customerGstin,
      'challan_no': challanNo,
      'challan_date': challanDate,
      'order_no': orderNo,
      'order_date': orderDate,
      'transporter_name': transporterName,
      'lr_no': lrNo,
      'lr_date': lrDate,
      'sub_total': subTotal,
      'cgst_total': cgstTotal,
      'sgst_total': sgstTotal,
      'round_off': effectiveRoundOff,
      'auto_round_off': autoRoundOff ? 1 : 0,
      'grand_total': grandTotal,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
      'updated_at': now,
    };
  }

  factory Invoice.fromMap(
    Map<String, Object?> map, {
    List<InvoiceItem> items = const [],
  }) {
    return Invoice(
      id: map['id'] as int?,
      invoiceNo: (map['invoice_no'] as String?) ?? '',
      invoiceDate: DateTime.tryParse((map['invoice_date'] as String?) ?? '') ??
          DateTime.now(),
      memoType: (map['memo_type'] as String?) ?? 'Cash/Debit Memo',
      copyLabel:
          (map['copy_label'] as String?) ?? 'Original/ Duplicate/ Triplicate',
      customerId: map['customer_id'] as int?,
      customerName: (map['customer_name'] as String?) ?? '',
      customerAddress: (map['customer_address'] as String?) ?? '',
      customerDistrict: (map['customer_district'] as String?) ?? '',
      customerState: (map['customer_state'] as String?) ?? '',
      customerGstin: (map['customer_gstin'] as String?) ?? '',
      challanNo: (map['challan_no'] as String?) ?? '',
      challanDate: (map['challan_date'] as String?) ?? '',
      orderNo: (map['order_no'] as String?) ?? '',
      orderDate: (map['order_date'] as String?) ?? '',
      transporterName: (map['transporter_name'] as String?) ?? '',
      lrNo: (map['lr_no'] as String?) ?? '',
      lrDate: (map['lr_date'] as String?) ?? '',
      roundOff: ((map['round_off'] as num?) ?? 0).toDouble(),
      autoRoundOff: ((map['auto_round_off'] as int?) ?? 1) == 1,
      items: items,
      createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? ''),
    );
  }
}
