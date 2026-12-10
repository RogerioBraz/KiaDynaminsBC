enum 50341 "KINTO Negotiation Type"
{
    Extensible = true;
    Caption = 'Negotiation Type';

    // KIN003 "Negotiation and Contract Types" v1.3 (06/07/2026).
    // Define a origem da negociacao e o que ela pode conter.

    value(0; "New Contract")
    {
        Caption = 'New contract';
        // primeiro contrato do lead, OU novo Master Agreement de cliente que
        // ja tem contrato. Gera novo numero serializado.
    }
    value(1; "Add Vehicles")
    {
        Caption = 'Addition of new vehicles';
        // cliente adiciona unidades num contrato existente (0 km ou REKINTO)
    }
    value(2; "Renewal New Vehicle")
    {
        Caption = 'Renewal with new vehicle';
        // saldos do veiculo original sao encerrados; novo ciclo comeca
    }
    value(3; "Renewal Same Vehicle")
    {
        Caption = 'Renewal with the same vehicle';
        // mantem saldos + novas condicoes (extensao + renegociacao)
    }
    value(4; Extension)
    {
        Caption = 'Extension';
        // so veiculos ja em operacao; muda apenas a data de fim
    }
    value(5; Renegotiation)
    {
        Caption = 'Renegotiation';
        // altera condicoes dos veiculos em operacao (nao muda vigencia)
    }
}
