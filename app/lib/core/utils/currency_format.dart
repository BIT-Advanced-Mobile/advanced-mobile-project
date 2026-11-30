import 'package:intl/intl.dart';

final _fcfaFormatter = NumberFormat.decimalPattern('fr_FR');

String formatFcfa(num amount) =>
    '${_fcfaFormatter.format(amount.round())} FCFA';
