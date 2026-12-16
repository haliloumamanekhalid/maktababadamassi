import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/audio_model.dart';
import '../models/category_model.dart';

class SupabaseService {
  SupabaseClient get _client => Supabase.instance.client;

  Future<bool> get isOnline async {
    try {
      await _client.from('categories').select('id').limit(1);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<AudioModel>> fetchAudios({String? categoryId}) async {
    try {
      var query = _client
          .from('audios')
          .select('*, categories(name, name_ar)')
          .eq('is_public', true);

      if (categoryId != null) {
        query = query.eq('category_id', categoryId);
      }

      final data = await query
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 8)); // ⭐ timeout

      print('✅ fetchAudios: ${data.length} audios');
      return data.map((e) => AudioModel.fromJson(e)).toList();
    } catch (e) {
      print('❌ fetchAudios erreur: $e');
      return [];
    }
  }

  Future<List<CategoryModel>> fetchCategories() async {
    try {
      final data = await _client
          .from('categories')
          .select()
          .order('name')
          .timeout(const Duration(seconds: 8)); // ⭐ timeout
      return data.map((e) => CategoryModel.fromJson(e)).toList();
    } catch (e) {
      print('❌ fetchCategories erreur: $e');
      return [];
    }
  }

  Future<void> incrementPlays(String audioId) async {
    try {
      await _client.rpc('increment_counter', params: {
        'table_name': 'audios',
        'column_name': 'plays',
        'row_id': audioId,
      });
    } catch (_) {}
  }

  Future<void> incrementDownloads(String audioId) async {
    try {
      await _client.rpc('increment_counter', params: {
        'table_name': 'audios',
        'column_name': 'downloads',
        'row_id': audioId,
      });
    } catch (_) {}
  }
}
