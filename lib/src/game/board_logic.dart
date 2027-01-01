import 'dart:math';

import '../models/piece.dart';

class ClearResult {
  const ClearResult({
    required this.rows,
    required this.columns,
    required this.cells,
  });

  final List<int> rows;
  final List<int> columns;
  final Set<Point<int>> cells;

  int get lineCount => rows.length + columns.length;
  bool get isEmpty => cells.isEmpty;
}

class BoardLogic {
  const BoardLogic._();

  static const size = 8;
  static List<List<int?>> emptyBoard() =>
      List.generate(size, (_) => List<int?>.filled(size, null));

  static int filledCount(List<List<int?>> board) =>
      board.fold<int>(0, (sum, row) => sum + row.whereType<int>().length);

  static bool canPlace(List<List<int?>> board, Piece piece, int row, int col) {
    for (final cell in piece.cells) {
      final r = row + cell.row;
      final c = col + cell.col;
      if (r < 0 || r >= size || c < 0 || c >= size || board[r][c] != null) {
        return false;
      }
    }
    return true;
  }

  static List<List<int?>> place(
    List<List<int?>> board,
    Piece piece,
    int row,
    int col,
  ) {
    if (!canPlace(board, piece, row, col)) {
      throw StateError('Piece does not fit at ($row, $col).');
    }
    final next = board.map((line) => List<int?>.of(line)).toList();
    for (final cell in piece.cells) {
      next[row + cell.row][col + cell.col] = piece.color;
    }
    return next;
  }

  static ClearResult findClears(List<List<int?>> board) {
    final rows = <int>[];
    final columns = <int>[];
    for (var r = 0; r < size; r++) {
      if (board[r].every((value) => value != null)) rows.add(r);
    }
    for (var c = 0; c < size; c++) {
      if (List.generate(
        size,
        (r) => board[r][c],
      ).every((value) => value != null)) {
        columns.add(c);
      }
    }
    final cells = <Point<int>>{};
    for (final row in rows) {
      for (var col = 0; col < size; col++) {
        cells.add(Point(row, col));
      }
    }
    for (final col in columns) {
      for (var row = 0; row < size; row++) {
        cells.add(Point(row, col));
      }
    }
    return ClearResult(rows: rows, columns: columns, cells: cells);
  }

  static List<List<int?>> clear(List<List<int?>> board, Set<Point<int>> cells) {
    final next = board.map((line) => List<int?>.of(line)).toList();
    for (final cell in cells) {
      next[cell.x][cell.y] = null;
    }
    return next;
  }

  static bool hasAnyMove(List<List<int?>> board, Iterable<Piece> pieces) {
    for (final piece in pieces) {
      for (var row = 0; row <= size - piece.height; row++) {
        for (var col = 0; col <= size - piece.width; col++) {
          if (canPlace(board, piece, row, col)) return true;
        }
      }
    }
    return false;
  }
}
