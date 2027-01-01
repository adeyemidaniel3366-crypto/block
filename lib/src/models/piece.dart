import 'dart:math' as math;

class CellOffset {
  const CellOffset(this.row, this.col);

  final int row;
  final int col;
}

class PieceShape {
  const PieceShape(this.name, this.cells, this.weight);

  final String name;
  final List<CellOffset> cells;
  final int weight;

  int get width => cells.map((cell) => cell.col).reduce(math.max) + 1;
  int get height => cells.map((cell) => cell.row).reduce(math.max) + 1;
}

class Piece {
  const Piece({required this.shape, required this.color});

  final PieceShape shape;
  final int color;

  List<CellOffset> get cells => shape.cells;
  int get width => shape.width;
  int get height => shape.height;
  String get name => shape.name;
}

const pieceShapes = <PieceShape>[
  PieceShape('Dot', [CellOffset(0, 0)], 7),
  PieceShape('Line 2', [CellOffset(0, 0), CellOffset(0, 1)], 7),
  PieceShape('Line 3', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
  ], 6),
  PieceShape('Line 4', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(0, 3),
  ], 5),
  PieceShape('Line 5', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(0, 3),
    CellOffset(0, 4),
  ], 2),
  PieceShape('Line 2 vertical', [CellOffset(0, 0), CellOffset(1, 0)], 7),
  PieceShape('Line 3 vertical', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(2, 0),
  ], 6),
  PieceShape('Line 4 vertical', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(2, 0),
    CellOffset(3, 0),
  ], 5),
  PieceShape('Line 5 vertical', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(2, 0),
    CellOffset(3, 0),
    CellOffset(4, 0),
  ], 2),
  PieceShape('Square 2', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
  ], 5),
  PieceShape('Square 3', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(1, 2),
    CellOffset(2, 0),
    CellOffset(2, 1),
    CellOffset(2, 2),
  ], 1),
  PieceShape('Rectangle 2×3', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(1, 2),
  ], 3),
  PieceShape('Rectangle 3×2', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(2, 0),
    CellOffset(2, 1),
  ], 3),
  PieceShape('L small', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(1, 1),
  ], 5),
  PieceShape('L small', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(1, 0),
  ], 5),
  PieceShape('L small', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(1, 1),
  ], 5),
  PieceShape('L small', [
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
  ], 5),
  PieceShape('L large', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(2, 0),
    CellOffset(2, 1),
    CellOffset(2, 2),
  ], 3),
  PieceShape('L large', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 0),
    CellOffset(2, 0),
  ], 3),
  PieceShape('L large', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 2),
    CellOffset(2, 2),
  ], 3),
  PieceShape('L large', [
    CellOffset(0, 2),
    CellOffset(1, 2),
    CellOffset(2, 0),
    CellOffset(2, 1),
    CellOffset(2, 2),
  ], 3),
  PieceShape('T', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 1),
  ], 4),
  PieceShape('T', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(2, 0),
    CellOffset(1, 1),
  ], 4),
  PieceShape('T', [
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(1, 2),
  ], 4),
  PieceShape('T', [
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(2, 1),
  ], 4),
  PieceShape('S', [
    CellOffset(0, 1),
    CellOffset(0, 2),
    CellOffset(1, 0),
    CellOffset(1, 1),
  ], 3),
  PieceShape('S vertical', [
    CellOffset(0, 0),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(2, 1),
  ], 3),
  PieceShape('Z', [
    CellOffset(0, 0),
    CellOffset(0, 1),
    CellOffset(1, 1),
    CellOffset(1, 2),
  ], 3),
  PieceShape('Z vertical', [
    CellOffset(0, 1),
    CellOffset(1, 0),
    CellOffset(1, 1),
    CellOffset(2, 0),
  ], 3),
];
