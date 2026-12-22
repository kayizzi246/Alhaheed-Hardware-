'use client';

import { useEffect, useMemo, useState } from 'react';
import {
  flexRender, getCoreRowModel, getPaginationRowModel, getSortedRowModel, useReactTable,
} from '@tanstack/react-table';
import { ArrowDown, ArrowUp, ChevronLeft, ChevronRight, ChevronsUpDown } from 'lucide-react';
import { cn } from '@/lib/cn';
import { Button, Input, Table, TableWrap, Td, Th, Tr } from '@/components/ui';

/**
 * One table for the panel's long lists (TanStack Table): tap a heading
 * to sort, type to find, and pages of 25 so a long list stays quick.
 *
 * columns: [{
 *   id, header,
 *   cell:   (row) => what to show,
 *   sort:   (row) => value to sort by (leave out: the heading does not sort),
 *   find:   (row) => text the search box looks in,
 *   num:    true for numbers (right side),
 *   className, headClassName,
 * }]
 *
 * search: words for the search box, or leave out for no box (when the
 * page has its own search that asks the server).
 */
export function DataTable({
  data, columns, search, onRow, rowClassName, pageSize = 25, initialSort, empty, className,
}) {
  const [q, setQ] = useState('');
  const [sorting, setSorting] = useState(initialSort ? [initialSort] : []);
  const [pagination, setPagination] = useState({ pageIndex: 0, pageSize });

  // The search box: every column that says where to look.
  const rows = useMemo(() => {
    const words = q.trim().toLowerCase().split(/\s+/).filter(Boolean);
    if (!words.length) return data || [];
    const finders = columns.filter((c) => c.find || c.sort);
    return (data || []).filter((r) => {
      const text = finders.map((c) => String((c.find || c.sort)(r) ?? '')).join(' ').toLowerCase();
      return words.every((w) => text.includes(w));
    });
  }, [data, columns, q]);

  // New words in the box: back to page one.
  useEffect(() => { setPagination((p) => ({ ...p, pageIndex: 0 })); }, [q]);

  const defs = useMemo(() => columns.map((c) => ({
    id: c.id,
    accessorFn: c.sort || (() => null),
    enableSorting: !!c.sort,
    sortUndefined: 'last',
    header: c.header,
    cell: (info) => c.cell(info.row.original),
    meta: c,
  })), [columns]);

  const table = useReactTable({
    data: rows,
    columns: defs,
    state: { sorting, pagination },
    onSortingChange: setSorting,
    onPaginationChange: setPagination,
    // The list refreshes by itself every few seconds: stay on this page.
    autoResetPageIndex: false,
    getCoreRowModel: getCoreRowModel(),
    getSortedRowModel: getSortedRowModel(),
    getPaginationRowModel: getPaginationRowModel(),
  });

  // The list got shorter (a refresh, a delete): never stay on an empty page.
  const pages = Math.max(1, table.getPageCount());
  useEffect(() => {
    if (pagination.pageIndex > pages - 1) setPagination((p) => ({ ...p, pageIndex: pages - 1 }));
  }, [pages, pagination.pageIndex]);

  const from = rows.length ? pagination.pageIndex * pagination.pageSize + 1 : 0;
  const to = Math.min(rows.length, (pagination.pageIndex + 1) * pagination.pageSize);

  return (
    <div className={className}>
      {search && (
        <div className="border-b border-line px-4 py-3">
          <Input type="search" value={q} onChange={(e) => setQ(e.target.value)} placeholder={search} className="w-full sm:max-w-[320px]" />
        </div>
      )}
      {!rows.length ? (
        empty || <p className="px-4 py-10 text-center text-[12.5px] text-ink-muted">Nothing found.</p>
      ) : (
        <TableWrap>
          <Table>
            <thead>
              {table.getHeaderGroups().map((g) => (
                <tr key={g.id}>
                  {g.headers.map((h) => {
                    const c = h.column.columnDef.meta;
                    const dir = h.column.getIsSorted();
                    const label = flexRender(h.column.columnDef.header, h.getContext());
                    return (
                      <Th key={h.id} num={c.num} className={c.headClassName}
                        aria-sort={dir ? (dir === 'asc' ? 'ascending' : 'descending') : undefined}>
                        {h.column.getCanSort() ? (
                          <button
                            type="button"
                            onClick={h.column.getToggleSortingHandler()}
                            className={cn(
                              'inline-flex items-center gap-1 uppercase tracking-[.07em] transition-colors hover:text-ink',
                              dir && 'text-ink',
                              c.num && 'flex-row-reverse'
                            )}
                          >
                            {label}
                            {dir === 'asc' ? <ArrowUp className="size-3.5" />
                              : dir === 'desc' ? <ArrowDown className="size-3.5" />
                                : <ChevronsUpDown className="size-3.5 opacity-40" />}
                          </button>
                        ) : label}
                      </Th>
                    );
                  })}
                </tr>
              ))}
            </thead>
            <tbody>
              {table.getRowModel().rows.map((r) => (
                <Tr key={r.id} onClick={onRow ? () => onRow(r.original) : undefined}
                  className={cn(onRow && 'cursor-pointer', rowClassName?.(r.original))}>
                  {r.getVisibleCells().map((cell) => {
                    const c = cell.column.columnDef.meta;
                    return (
                      <Td key={cell.id} num={c.num} className={c.className}>
                        {flexRender(cell.column.columnDef.cell, cell.getContext())}
                      </Td>
                    );
                  })}
                </Tr>
              ))}
            </tbody>
          </Table>
        </TableWrap>
      )}
      {rows.length > pagination.pageSize && (
        <div className="flex items-center justify-between gap-3 border-t border-line px-4 py-2.5">
          <span className="tnum text-[12.5px] text-ink-muted">{from}–{to} of {rows.length}</span>
          <div className="flex items-center gap-2">
            <Button variant="outline" size="sm" onClick={() => table.previousPage()} disabled={!table.getCanPreviousPage()} aria-label="Back">
              <ChevronLeft />
            </Button>
            <span className="tnum text-[12.5px] text-ink-2">{pagination.pageIndex + 1} / {pages}</span>
            <Button variant="outline" size="sm" onClick={() => table.nextPage()} disabled={!table.getCanNextPage()} aria-label="Next">
              <ChevronRight />
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}
