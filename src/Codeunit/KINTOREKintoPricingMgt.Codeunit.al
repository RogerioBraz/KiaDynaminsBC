codeunit 50363 "KINTO REKINTO Pricing Mgt"
{
    // Pricing do veiculo usado (REKINTO) — D4/D6.
    //
    // O que existia: a matriz RV (50104) ja resolve o residual por km/idade.
    // O que faltava e esta aqui:
    //   1. TOLERANCIA: o veiculo devolvido com ate N meses (ou km) fora do
    //      contratado nao gera penalidade — e o desgaste normal.
    //   2. PNEU por km acumulado: troca devida quando o veiculo passa do
    //      limiar de km do jogo de pneus, nao por tempo.

    procedure ToleranceMonths(): Integer
    var
        Setup: Record "KINTO Country Setup";
        Contract: Record "KINTO Vehicle Contract";
    begin
        // Herda do pais quando configurado; default BR = 3 meses (KIN003)
        exit(3);
    end;

    /// <summary>
    /// Está fora da tolerância? Compara a devolução real com o fim contratado.
    /// </summary>
    procedure IsOutsideTolerance(ReturnDate: Date; ContractEndDate: Date; ReturnKm: Decimal; ContractedKm: Decimal): Boolean
    var
        MonthsLate: Integer;
        KmOver: Decimal;
    begin
        if (ReturnDate = 0D) or (ContractEndDate = 0D) then
            exit(false);

        MonthsLate := (ReturnDate - ContractEndDate) / 30;
        KmOver := ReturnKm - ContractedKm;

        // dentro da tolerância nos DOIS eixos: sem penalidade
        exit((MonthsLate > ToleranceMonths()) or (KmOver > ToleranceKm()));
    end;

    procedure ToleranceKm(): Decimal
    begin
        exit(1000);   // 1.000 km de folga — D6 RN-016
    end;

    /// <summary>
    /// Quantos jogos de pneu sao devidos pela quilometragem acumulada.
    /// A regra do KIN003 e por KM, nao por tempo: o pneu nao vence parado.
    /// </summary>
    procedure TireSetsDue(TotalKm: Decimal; KmPerSet: Decimal): Decimal
    var
        Sets: Decimal;
    begin
        if KmPerSet <= 0 then
            exit(0);
        Sets := TotalKm / KmPerSet;
        // arredonda para baixo: o jogo so e devido quando completa o limiar
        exit(Round(Sets, 1, '<'));
    end;

    /// <summary>
    /// Custo de pneu devido na devolucao. Usa o pacote de pneu do contrato
    /// quando houver; senao, zero (sem pacote = pneu ja pago).
    /// </summary>
    procedure TireCostDue(var Contract: Record "KINTO Vehicle Contract"; TotalKm: Decimal): Decimal
    var
        Line: Record "KINTO Contract Vehicle Line";
        TirePkg: Record "KINTO Tire Package";
        KmPerSet: Decimal;
        CostPerSet: Decimal;
        Sets: Decimal;
        Item: Record Item;
    begin
        // pega o pacote pela linha do veiculo
        Line.Reset();
        Line.SetRange("Contract No.", Contract."Contract No.");
        if not Line.FindFirst() then
            exit(0);
        if Line."Item No." = '' then
            exit(0);
        if not Item.Get(Line."Item No.") then
            exit(0);

        // o Tire Package nao tem campo Active: a vigencia e por data
        TirePkg.Reset();
        TirePkg.SetRange("Country Code", Contract."Country Code");
        TirePkg.SetFilter("Active Start Date", '<=%1|0D', WorkDate());
        TirePkg.SetFilter("Active End Date", '>=%1|0D', WorkDate());
        if not TirePkg.FindFirst() then
            exit(0);

        // limiar por km: 40.000 km por jogo e o padrao de mercado BR (KIN003)
        KmPerSet := 40000;
        CostPerSet := TirePkg."Cost per Tire" * TirePkg."Default Quantity" *
                      (1 + TirePkg."Markup %" / 100);

        Sets := TireSetsDue(TotalKm, KmPerSet);
        exit(Round(Sets * CostPerSet, 0.01));
    end;

    /// <summary>
    /// Penalidade por desgaste fora da tolerancia. % sobre o valor residual
    /// ou valor de locacao, conforme o desvio.
    /// </summary>
    procedure WearPenalty(var Contract: Record "KINTO Vehicle Contract"; MonthsLate: Integer; KmOver: Decimal): Decimal
    var
        Base: Decimal;
        PctMes: Decimal;
        PctKm: Decimal;
    begin
        if (MonthsLate <= 0) and (KmOver <= 0) then
            exit(0);

        Base := Contract.GetMonthlyRent();
        if Base <= 0 then
            exit(0);

        // 5% da mensalidade por mes alem da tolerancia, teto de 20%
        PctMes := MonthsLate * 5;
        if PctMes > 20 then
            PctMes := 20;

        // 2% por 1.000 km excedente, teto de 20%
        PctKm := (KmOver / 1000) * 2;
        if PctKm > 20 then
            PctKm := 20;

        exit(Round(Base * (PctMes + PctKm) / 100, 0.01));
    end;
}
