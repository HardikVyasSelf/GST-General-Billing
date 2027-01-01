import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/billing_models.dart';
import '../data/repositories/billing_repository.dart';
import '../services/license_service.dart';

final licenseStatusProvider = FutureProvider<LicenseInfo>((ref) async {
  return LicenseService.instance.checkLicense();
});

final companySettingsProvider = FutureProvider<CompanySettings>((ref) async {
  return BillingRepository.instance.getCompanySettings();
});

final customerSearchProvider = StateProvider<String>((ref) => '');

final customersProvider = FutureProvider<List<Customer>>((ref) async {
  final query = ref.watch(customerSearchProvider);
  return BillingRepository.instance.getCustomers(query: query);
});

final productSearchProvider = StateProvider<String>((ref) => '');

final productsProvider = FutureProvider<List<ProductItem>>((ref) async {
  final query = ref.watch(productSearchProvider);
  return BillingRepository.instance.getProducts(query: query);
});

final invoiceSearchProvider = StateProvider<String>((ref) => '');

final invoicesProvider = FutureProvider<List<Invoice>>((ref) async {
  final query = ref.watch(invoiceSearchProvider);
  return BillingRepository.instance.getInvoices(query: query);
});
