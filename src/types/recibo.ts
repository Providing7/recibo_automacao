import type { Tables, TablesInsert } from "@/types/database.generated";

export type Recibo = Tables<"recibos">;

export type ReciboInsert = TablesInsert<"recibos">;

export type ReciboInput = Omit<
  Recibo,
  "id" | "user_id" | "numero" | "created_at" | "updated_at" | "deleted_at"
>;