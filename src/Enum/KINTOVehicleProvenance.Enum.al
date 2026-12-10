enum 50340 "KINTO Vehicle Provenance"
{
    Extensible = true;
    Caption = 'Vehicle Provenance';

    // KIN003 Negotiation and Contract Types (v1.3): cada tipo de negociacao
    // admite uma ou outra procedencia.
    //   New Contract      -> 0 km OU REKINTO
    //   Add vehicles      -> 0 km OU REKINTO
    //   Renewal new veh.  -> 0 km OU REKINTO
    //   Extension         -> so veiculo JA em operacao
    //   Renewal same veh. -> so veiculo JA em operacao

    value(0; "0 km") { Caption = '0 km (new vehicle)'; }
    value(1; REKINTO) { Caption = 'REKINTO (used vehicle)'; }
}
