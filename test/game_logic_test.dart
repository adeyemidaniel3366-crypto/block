import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:block/src/game/board_logic.dart';
import 'package:block/src/game/game_controller.dart';
import 'package:block/src/game/piece_generator.dart';
import 'package:block/src/game/scoring.dart';
import 'package:block/src/models/piece.dart';

void main() {
  group('board rules', () {
    test('includes the 29 requested fixed orientations', () {
      expect(pieceShapes, hasLength(29));
    });

    test('validates bounds and overlap and places without mutating source', () {
      final board = BoardLogic.emptyBoard();
      const piece = Piece(
        shape: PieceShape('Dot', [CellOffset(0, 0)], 1),
        color: 3,
      );
      expect(BoardLogic.canPlace(board, piece, 7, 7), isTrue);
      expect(BoardLogic.canPlace(board, piece, 8, 7), isFalse);
      final filled = BoardLogic.place(board, piece, 7, 7);
      expect(filled[7][7], 3);
      expect(board[7][7], isNull);
      expect(BoardLogic.canPlace(filled, piece, 7, 7), isFalse);
    });

    test(
      'clears complete rows and columns at once and counts intersections once',
      () {
        final board = BoardLogic.emptyBoard();
        for (var col = 0; col < 8; col++) {
          board[2][col] = col % 7;
          board[5][col] = col % 7;
        }
        for (var row = 0; row < 8; row++) {
          board[row][3] = row % 7;
        }
        final clear = BoardLogic.findClears(board);
        expect(clear.rows, [2, 5]);
        expect(clear.columns, [3]);
        expect(clear.lineCount, 3);
        expect(clear.cells.length, 22); // 8 + 8 + 8 - 2 intersections.
        final after = BoardLogic.clear(board, clear.cells);
        expect(after[2].every((cell) => cell == null), isTrue);
        expect(
          after.map((row) => row[3]).every((cell) => cell == null),
          isTrue,
        );
      },
    );

    test('detects a dead board', () {
      final board = List.generate(8, (_) => List<int?>.filled(8, 0));
      board[0][0] = null;
      const single = Piece(
        shape: PieceShape('Dot', [CellOffset(0, 0)], 1),
        color: 0,
      );
      const lineTwo = Piece(
        shape: PieceShape('Line 2', [CellOffset(0, 0), CellOffset(0, 1)], 1),
        color: 0,
      );
      expect(BoardLogic.hasAnyMove(board, [single]), isTrue);
      expect(BoardLogic.hasAnyMove(board, [lineTwo]), isFalse);
      board[0][0] = 0;
      expect(BoardLogic.hasAnyMove(board, [single]), isFalse);
    });
  });

  group('scoring and deals', () {
    test('uses the complete clear table and capped score multiplier', () {
      expect([1, 2, 3, 4, 5, 8].map(Scoring.clearBasePoints).toList(), [
        10,
        30,
        60,
        100,
        150,
        150,
      ]);
      expect(Scoring.clearPoints(2, 3), 90);
      expect(Scoring.clearPoints(2, 8), 150);
      expect(Scoring.nextCombo(0, true), 1);
      expect(Scoring.nextCombo(1, true), 2);
      expect(Scoring.nextCombo(5, true), 6);
      expect(Scoring.nextCombo(9, true), 10);
      expect(Scoring.nextCombo(10, true), 10);
      expect(Scoring.nextCombo(3, false), 0);
      expect(Scoring.comboCoins(4), 30);
    });

    test('seeded deals contain a playable piece when a shape can fit', () {
      final board = List.generate(8, (_) => List<int?>.filled(8, 0));
      board[7][7] = null;
      final generator = PieceGenerator(Random(14));
      final deal = generator.deal(board);
      expect(deal, hasLength(3));
      expect(BoardLogic.hasAnyMove(board, deal), isTrue);
    });

    test('dead boards still receive a tray after the bounded rerolls', () {
      final board = List.generate(8, (_) => List<int?>.filled(8, 0));
      final deal = PieceGenerator(Random(2)).deal(board);
      expect(deal, hasLength(3));
      expect(BoardLogic.hasAnyMove(board, deal), isFalse);
    });
  });

  test('revive clears the fullest row and column and brings play back', () {
    final game = GameController(random: Random(9));
    game.board = List.generate(8, (_) => List<int?>.filled(8, 1));
    game.board[0][0] = null;
    game.board[0][1] = null;
    game.tray = [
      const Piece(shape: PieceShape('Dot', [CellOffset(0, 0)], 1), color: 0),
    ];
    game.isGameOver = true;
    game.screen = AppScreen.gameOver;

    expect(game.revive(), isTrue);
    expect(game.reviveUsed, isTrue);
    expect(game.isGameOver, isFalse);
    expect(game.screen, AppScreen.game);
    expect(game.board[7][2], isNull); // Most-filled column is cleared.
    expect(
      game.board[1].every((cell) => cell == null),
      isTrue,
    ); // First tied most-filled row is cleared.
    expect(BoardLogic.hasAnyMove(game.board, game.tray), isTrue);
  });

  test('game ends when every remaining tray piece is blocked', () {
    final game = GameController(random: Random(12));
    game.board = List.generate(8, (_) => List<int?>.filled(8, 1));
    for (var index = 0; index < 8; index++) {
      game.board[index][index] = null;
    }
    game.board[0][2] = null;
    game.tray = [
      const Piece(shape: PieceShape('Dot', [CellOffset(0, 0)], 1), color: 0),
      const Piece(
        shape: PieceShape('Square 2', [
          CellOffset(0, 0),
          CellOffset(0, 1),
          CellOffset(1, 0),
          CellOffset(1, 1),
        ], 1),
        color: 1,
      ),
    ];
    game.screen = AppScreen.game;

    expect(game.placePiece(0, 0, 2), isTrue);
    expect(game.isGameOver, isTrue);
    expect(game.screen, AppScreen.gameOver);
    expect(game.gamesPlayed, 1);
  });

  test(
    'suppresses first-run New Best and fires it once on a later run',
    () async {
      final game = GameController(random: Random(7));
      await game.startGame();
      game.tray = [
        const Piece(shape: PieceShape('Dot', [CellOffset(0, 0)], 1), color: 2),
      ];
      expect(game.placePiece(0, 0, 0), isTrue);
      expect(game.bestScore, 1);
      expect(game.newBestThisGame, isFalse);

      await game.startGame();
      game.tray = [
        const Piece(
          shape: PieceShape('Square 2', [
            CellOffset(0, 0),
            CellOffset(0, 1),
            CellOffset(1, 0),
            CellOffset(1, 1),
          ], 1),
          color: 4,
        ),
      ];
      expect(game.placePiece(0, 0, 0), isTrue);
      expect(game.newBestThisGame, isTrue);
      expect(game.effect?.newBest, isTrue);
    },
  );

  test('hammer only clears occupied cells and costs one use', () {
    final game = GameController(random: Random(8));
    game.screen = AppScreen.game;
    game.board[4][4] = 3;
    game.hammers = 1;
    game.armHammer();
    game.tapCell(2, 2);
    expect(game.hammers, 1);
    expect(game.hammerArmed, isTrue);
    game.tapCell(4, 4);
    expect(game.hammers, 0);
    expect(game.board[4][4], isNull);
    expect(game.hammerArmed, isFalse);
  });
}
