import { z } from "zod";

import { valorBrlParaNumero } from "@/lib/format";
import type { ReciboInput } from "@/types/recibo";

const VALOR_MAXIMO = 9_999_999_999.99;

const textoObrigatorio = (campo: string, maximo: number) =>
  z
    .string({ error: `Informe ${campo}.` })
    .trim()
    .min(1, `Informe ${campo}.`)
    .max(maximo, `${campo} deve ter no máximo ${maximo} caracteres.`);

const dataSchema = z
  .string({ error: "Informe a data." })
  .trim()
  .min(1, "Informe a data.")
  .pipe(z.iso.date({ error: "Data inválida (use AAAA-MM-DD)." }));

const valorSchema = z
  .union([z.string(), z.number()], { error: "Informe o valor." })
  .transform((entrada) => valorBrlParaNumero(entrada))
  .pipe(
    z
      .number({ error: "Informe um valor válido." })
      .positive("Informe um valor maior que zero.")
      .max(VALOR_MAXIMO, "Valor acima do limite (R$ 9.999.999.999,99).")
      .refine(
        (valor) => Math.abs(valor * 100 - Math.round(valor * 100)) < 1e-6,
        "Use no máximo duas casas decimais.",
      ),
  );

const cpfSchema = z
  .string({ error: "O CPF deve ser texto." })
  .trim()
  .max(50, "O CPF deve ter no máximo 50 caracteres.")
  .nullish()
  .transform((valor) => (!valor ? null : valor));

export const reciboInputSchema = z.object({
  data: dataSchema,
  valor: valorSchema,
  descricao: textoObrigatorio("a descrição", 2000),
  paciente: textoObrigatorio("o paciente", 200),
  cpf: cpfSchema,
  protetico: textoObrigatorio("o protético", 200),
  dentista: textoObrigatorio("o dentista", 200),
});

/** O que o formulário entrega (valor pode vir como string "R$ 450,00"). */
export type ReciboFormulario = z.input<typeof reciboInputSchema>;

/** Valida e normaliza para ReciboInput. Lança ZodError se inválido. */
export function validarRecibo(entrada: unknown): ReciboInput {
  return reciboInputSchema.parse(entrada);
}