/** Money formatting with thousands separators. Western digits keep tabular
 *  columns aligned and scannable across both languages. */
export const formatMoney = (n: number) => n.toLocaleString('en-US');
