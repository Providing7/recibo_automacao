const FORMATO_DATA_ISO = /^(\d{4})-(\d{2})-(\d{2})$/;

const MOEDA_BRL = new Intl.NumberFormat("pt-BR", {
    style: "currency",
    currency: "BRL",
});

export function formatarData(dataIso: string): string {
    const partes = FORMATO_DATA_ISO.exec(dataIso);
    if(!partes) {
        throw new Error(`Data inválida "${dataIso}": esperado o formato AAAA-MM-DD.`);
    }

    const [, ano, mes, dia] = partes;
    const anoNum = Number(ano);
    const mesNum = Number(mes);
    const diaNum = Number(dia);
    const verificacao = new Date(0);
    verificacao.setUTCFullYear(anoNum, mesNum - 1, diaNum);

    if (
        verificacao.getUTCFullYear() !== anoNum ||
        verificacao.getUTCMonth() + 1 !== mesNum ||
        verificacao.getUTCDate() !== diaNum
    ) {
        throw new Error(`Data inválida "${dataIso}": data inexistente no calendário.`);
    }

    return `${dia}/${mes}/${ano.slice(2)}`;
}

export function formatarValor(valor: number): string {
    if(!Number.isFinite(valor)) {
        throw new Error(`Valor inválido para exibição: ${valor}.`);
    }

    return MOEDA_BRL.format(valor).replace(/[\u00A0\u202F]/g, " ");
}

export function formatarNumero(numero: number): string {
    if(!Number.isInteger(numero) || numero < 1) {
        throw new Error(`Número de recibo inválido: ${numero}.`);
    }

    return String(numero).padStart(3, "0");
}

export function valorBrlParaNumero(entrada: string | number): number {
  if (typeof entrada === "number") {
    return entrada;
  }

  const limpo = entrada
    .trim()
    .replace(/^(-?)R\$[\s\u00A0\u202F]*/i, "$1");
  if (limpo === "") {
    return Number.NaN;
  }

  const normalizado = limpo.includes(",")
    ? limpo.replace(/\./g, "").replace(",", ".")
    : limpo;

  if (!/^-?\d+(\.\d+)?$/.test(normalizado)) {
    return Number.NaN;
  }

  return Number(normalizado);
}

/** Hoje no fuso local como AAAA-MM-DD (valor inicial do input type=date). */
export function hojeIso(agora: Date = new Date()): string {
  const ano = String(agora.getFullYear());
  const mes = String(agora.getMonth() + 1).padStart(2, "0");
  const dia = String(agora.getDate()).padStart(2, "0");
  return `${ano}-${mes}-${dia}`;
}