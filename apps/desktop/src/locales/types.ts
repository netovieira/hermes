/** Converte os literais de um catálogo em `string`, mantendo a mesma estrutura de chaves. */
export type TranslationShape<T> = {
  [K in keyof T]: T[K] extends string ? string : TranslationShape<T[K]>;
};
