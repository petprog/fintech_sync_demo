import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/wallet_entity.dart';

/// Repository contract for wallet/balance operations.
abstract class WalletRepository {
  /// Get the current user's wallet.
  Future<Either<Failure, WalletEntity>> getWallet();

  /// Watch the wallet balance as a reactive stream.
  Stream<WalletEntity?> watchBalance();

  /// Update the wallet balance locally (e.g., after Isolate recomputation).
  Future<Either<Failure, WalletEntity>> updateBalance(double newBalance);
}
