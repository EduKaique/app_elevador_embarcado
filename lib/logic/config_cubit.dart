import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigCubit extends Cubit<String?> {
  ConfigCubit(this._prefs) : super(_prefs.getString(chave));

  static const chave = 'ip_elevador';
  final SharedPreferences _prefs;

  Future<void> salvar(String ip) async {
    final limpo = ip.trim();
    await _prefs.setString(chave, limpo);
    emit(limpo);
  }
}
