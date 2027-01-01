import 'dart:math';

import '../models/piece.dart';
import 'board_logic.dart';

class PieceGenerator {
  PieceGenerator(this.random);

  final Random random;

  Piece _next() {
    final total = pieceShapes.fold<int>(0, (sum, shape) => sum + shape.weight);
    var roll = random.nextInt(total);
    var shape = pieceShapes.last;
    for (final candidate in pieceShapes) {
      roll -= candidate.weight;
      if (roll < 0) {
        shape = candidate;
        break;
      }
    }
    return Piece(shape: shape, color: random.nextInt(7));
  }

  List<Piece> deal(List<List<int?>> board) {
    var latest = List.generate(3, (_) => _next());
    for (
      var attempt = 0;
      attempt < 20 && !BoardLogic.hasAnyMove(board, latest);
      attempt++
    ) {
      latest = List.generate(3, (_) => _next());
    }
    if (!BoardLogic.hasAnyMove(board, latest)) {
      final fittingShapes = pieceShapes
          .where(
            (shape) =>
                BoardLogic.hasAnyMove(board, [Piece(shape: shape, color: 0)]),
          )
          .toList();
      if (fittingShapes.isNotEmpty) {
        final guaranteedPiece = Piece(
          shape: fittingShapes[random.nextInt(fittingShapes.length)],
          color: random.nextInt(7),
        );
        latest[random.nextInt(latest.length)] = guaranteedPiece;
      }
    }
    return latest;
  }

  Piece dealOne(
    List<List<int?>> board, [
    List<Piece> existingRemaining = const [],
  ]) {
    if (existingRemaining.isNotEmpty &&
        BoardLogic.hasAnyMove(board, existingRemaining)) {
      return _next();
    }
    var candidate = _next();
    for (
      var attempt = 0;
      attempt < 20 && !BoardLogic.hasAnyMove(board, [candidate]);
      attempt++
    ) {
      candidate = _next();
    }
    if (!BoardLogic.hasAnyMove(board, [candidate])) {
      final fittingShapes = pieceShapes
          .where(
            (shape) =>
                BoardLogic.hasAnyMove(board, [Piece(shape: shape, color: 0)]),
          )
          .toList();
      if (fittingShapes.isNotEmpty) {
        return Piece(
          shape: fittingShapes[random.nextInt(fittingShapes.length)],
          color: random.nextInt(7),
        );
      }
    }
    return candidate;
  }
}
