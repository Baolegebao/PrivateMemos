import { describe, expect, it } from 'vitest';
import { normalizeState } from './store';

describe('state normalization', () => {
  it('restores the last ledger book from the newest existing entry for older state', () => {
    const usedBook = book('used-book', 'Used book', '2026-07-01T00:00:00.000Z');
    const newBlankBook = book('new-blank-book', 'New blank book', '2026-07-03T00:00:00.000Z');
    const state = normalizeState({
      ledgerBooks: [newBlankBook, usedBook],
      ledgerEntries: [entry('entry-1', usedBook.id, '2026-07-04T00:00:00.000Z')]
    });

    expect(state.lastLedgerBookId).toBe(usedBook.id);
  });
});

function book(id: string, name: string, updatedAt: string) {
  return { id, name, createdAt: updatedAt, updatedAt };
}

function entry(id: string, bookId: string, updatedAt: string) {
  return {
    id,
    bookId,
    personId: 'person-1',
    categoryId: 'category-1',
    type: 'expense' as const,
    amount: 1,
    date: updatedAt,
    memo: '',
    createdAt: updatedAt,
    updatedAt
  };
}
