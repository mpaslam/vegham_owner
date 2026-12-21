import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vegham_owner/core/constants/api_constants.dart';
import 'package:vegham_owner/core/network/api_client.dart';
import 'package:vegham_owner/core/storage/token_storage.dart';
import 'package:vegham_owner/features/products/bloc/products_bloc.dart';
import 'package:vegham_owner/features/products/models/product.dart';
import 'package:vegham_owner/features/products/repository/product_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiConstants.resolveImageUrl', () {
    test('resolves relative /api/ path without duplicating /api', () {
      expect(
        ApiConstants.resolveImageUrl('/api/products/images/abc123'),
        'http://127.0.0.1:5001/api/products/images/abc123',
      );
    });

    test('preserves full http and https URLs', () {
      expect(
        ApiConstants.resolveImageUrl('https://cdn.example.com/item.png'),
        'https://cdn.example.com/item.png',
      );
    });

    test('returns empty string for null or blank paths', () {
      expect(ApiConstants.resolveImageUrl(null), '');
      expect(ApiConstants.resolveImageUrl('   '), '');
    });
  });

  group('Product model image field', () {
    test('parses empty image string as null and preserves non-empty URL', () {
      final withoutImage = Product.fromJson({
        '_id': 'p1',
        'shop': 's1',
        'name': 'Tomato',
        'image': '',
        'category': 'Vegetables',
        'sellingPrice': 50,
        'unit': '1 kg',
        'quantity': 10,
      });
      expect(withoutImage.image, isNull);

      final withImage = Product.fromJson({
        '_id': 'p2',
        'shop': 's1',
        'name': 'Potato',
        'image': '/api/products/images/grid123',
        'category': 'Vegetables',
        'sellingPrice': 40,
        'unit': '1 kg',
        'quantity': 15,
      });
      expect(withImage.image, '/api/products/images/grid123');
    });
  });

  group('ProductsBloc image selection, validation, and upload integration', () {
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'vegham_owner_jwt_token': 'jwt-1',
      });
      tempDir = await Directory.systemTemp.createTemp('vegham_img_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'rejects unsupported file extension and files larger than 5 MB',
      () async {
        final badFile = File('${tempDir.path}/doc.txt')
          ..writeAsStringSync('hi');
        final bigFile = File('${tempDir.path}/big.jpg')
          ..writeAsBytesSync(List<int>.filled(5 * 1024 * 1024 + 1, 0));

        final apiClient = ApiClient(
          tokenStorage: TokenStorage(),
          httpClient: MockClient((_) async => http.Response('{}', 200)),
        );
        final bloc = ProductsBloc(
          productRepository: ProductRepository(apiClient: apiClient),
        );

        bloc.add(ProductImageSelected(filePath: badFile.path));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          (bloc.state as ProductsLoaded).imageError,
          contains('Unsupported image format'),
        );

        bloc.add(ProductImageSelected(filePath: bigFile.path));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect((bloc.state as ProductsLoaded).imageError, contains('5 MB'));

        await bloc.close();
      },
    );

    test(
      'uploads image via multipart before creating product and aborts on upload failure',
      () async {
        final validImage = File('${tempDir.path}/tomato.jpg')
          ..writeAsBytesSync([1, 2, 3, 4]);

        var uploadCalls = 0;
        var createCalls = 0;
        var shouldFailUpload = true;
        String? capturedAuthHeader;
        String? capturedCreatedImage;

        final mockClient = MockClient.streaming((request, bodyStream) async {
          if (request.url.path == '/api/products/upload-image') {
            uploadCalls++;
            capturedAuthHeader = request.headers['Authorization'];
            await bodyStream.drain<void>();
            if (shouldFailUpload) {
              return http.StreamedResponse(
                Stream.value(
                  utf8.encode(
                    jsonEncode({'success': false, 'message': 'Upload failed'}),
                  ),
                ),
                400,
              );
            }
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'success': true,
                    'message': 'Image uploaded successfully',
                    'imageUrl': '/api/products/images/GRIDFS_999',
                  }),
                ),
              ),
              200,
            );
          }

          if (request.url.path == '/api/products' && request.method == 'POST') {
            createCalls++;
            final bodyBytes = await bodyStream.toBytes();
            final decoded =
                jsonDecode(utf8.decode(bodyBytes)) as Map<String, dynamic>;
            capturedCreatedImage = decoded['image'] as String?;
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'success': true,
                    'message': 'Product created successfully',
                    'product': {
                      '_id': 'p-new',
                      'shop': 'shop-1',
                      'name': decoded['name'],
                      'image': decoded['image'],
                      'category': decoded['category'],
                      'sellingPrice': decoded['sellingPrice'],
                      'offerPrice': decoded['offerPrice'],
                      'unit': decoded['unit'],
                      'quantity': decoded['quantity'],
                      'description': decoded['description'],
                      'isAvailable': decoded['isAvailable'],
                    },
                  }),
                ),
              ),
              201,
            );
          }

          if (request.url.path == '/api/products/my-products') {
            return http.StreamedResponse(
              Stream.value(
                utf8.encode(
                  jsonEncode({
                    'success': true,
                    'products': [
                      {
                        '_id': 'p-new',
                        'shop': 'shop-1',
                        'name': 'Fresh Tomato',
                        'image': '/api/products/images/GRIDFS_999',
                        'category': 'Vegetables',
                        'sellingPrice': 100,
                        'offerPrice': 90,
                        'unit': '1 kg',
                        'quantity': 25,
                        'description': 'Fresh tomatoes',
                        'isAvailable': true,
                      },
                    ],
                  }),
                ),
              ),
              200,
            );
          }

          return http.StreamedResponse(Stream.value(utf8.encode('{}')), 404);
        });

        final apiClient = ApiClient(
          tokenStorage: TokenStorage(),
          httpClient: mockClient,
        );
        final bloc = ProductsBloc(
          productRepository: ProductRepository(apiClient: apiClient),
        );

        // 1. Upload failure should prevent product creation
        bloc.add(
          ProductCreateRequested(
            name: 'Fresh Tomato',
            localImagePath: validImage.path,
            category: 'Vegetables',
            sellingPrice: 100,
            offerPrice: 90,
            unit: '1 kg',
            quantity: 25,
            description: 'Fresh tomatoes',
            isAvailable: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(uploadCalls, 1);
        expect(createCalls, 0);
        expect(bloc.state, isA<ProductsFailure>());
        expect(
          (bloc.state as ProductsFailure).selectedImagePath,
          validImage.path,
        );

        // 2. Retry succeeds: uploads image then creates product with returned URL
        shouldFailUpload = false;
        bloc.add(
          ProductCreateRequested(
            name: 'Fresh Tomato',
            localImagePath: validImage.path,
            category: 'Vegetables',
            sellingPrice: 100,
            offerPrice: 90,
            unit: '1 kg',
            quantity: 25,
            description: 'Fresh tomatoes',
            isAvailable: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(uploadCalls, 2);
        expect(createCalls, 1);
        expect(capturedAuthHeader, 'Bearer jwt-1');
        expect(capturedCreatedImage, '/api/products/images/GRIDFS_999');
        expect(bloc.state, isA<ProductsActionSuccess>());

        await bloc.close();
      },
    );
  });
}
