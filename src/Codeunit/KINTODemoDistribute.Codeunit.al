codeunit 50335 "KINTO Contract Demo Distribute"
{
    // ============================================================
    // REDISTRIBUICAO DA BASE PARA TESTE DE CONSOLIDACAO
    // ============================================================
    //
    // Pedido do Rogerio (29/10): apagou a maior parte dos contratos e
    // deixou 68. Criar na migracao mais 2 clientes e dividir as 68 placas
    // entre os 3 clientes, para que a consolidacao por cliente tenha o que
    // agrupar de verdade.
    //
    // Distribuicao ROUND-ROBIN sobre os contratos ordenados por numero:
    //   68 contratos -> 23 / 23 / 22
    // Se um dos 3 clientes nao existir, e criado.
    //
    // IMPORTANTE: isto mexe no cadastro de clientes dos contratos. Serve
    // para DEMONSTRACAO. Em base real nao deve ser executado.
    // ============================================================

    procedure DistributeContracts(Customer1: Code[20]; Customer2: Code[20]; Customer3: Code[20]): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Customers: array[3] of Code[20];
        Target: Code[20];
        Index: Integer;
        Moved: Integer;
    begin
        EnsureDemoCustomers(Customer1, Customer2, Customer3);
        Customers[1] := Customer1;
        Customers[2] := Customer2;
        Customers[3] := Customer3;

        Index := 0;
        Contract.Reset();
        Contract.SetFilter("Vehicle Line Count", '>%1', 0);
        if Contract.FindSet() then
            repeat
                Index += 1;
                Target := Customers[((Index - 1) mod 3) + 1];
                if Contract."Customer No." <> Target then begin
                    Contract."Customer No." := Target;
                    Contract.Modify(true);
                    Moved += 1;
                end;
            until Contract.Next() = 0;

        exit(Moved);
    end;

    procedure EnsureDemoCustomers(var C1: Code[20]; var C2: Code[20]; var C3: Code[20])
    var
        Customer: Record Customer;
    begin
        if C1 = '' then
            C1 := GetOrCreateCustomer('KINTO DEMO A', 'Cliente Demo A - Frota Grande');
        if C2 = '' then
            C2 := GetOrCreateCustomer('KINTO DEMO B', 'Cliente Demo B - Frota Media');
        if C3 = '' then
            C3 := GetOrCreateCustomer('KINTO DEMO C', 'Cliente Demo C - Frota Pequena');
    end;

    local procedure GetOrCreateCustomer(Code: Code[20]; Name: Text[100]): Code[20]
    var
        Customer: Record Customer;
    begin
        if Customer.Get(Code) then begin
            // garante nome legivel para a tela
            if Customer.Name <> Name then begin
                Customer.Name := Name;
                Customer.Modify(true);
            end;
            exit(Customer."No.");
        end;

        Customer.Init();
        Customer."No." := Code;
        Customer.Name := Name;
        Customer."Customer Posting Group" := 'DOMESTIC';
        Customer."Gen. Bus. Posting Group" := 'DOMESTIC';
        Customer."VAT Bus. Posting Group" := 'DOMESTIC';
        Customer.Insert(true);
        exit(Customer."No.");
    end;

    // ============================================================
    // SIMULACAO — nao grava nada, so relata o que a consolidacao faria
    // ============================================================
    procedure SimulateConsolidation(): Text
    var
        Customer: Record Customer;
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Report: Text;
        CustTotal: Integer;
        CustContracts: Integer;
        CustToDelete: Integer;
        GrandTotal: Integer;
        GrandDelete: Integer;
    begin
        Customer.Reset();
        if Customer.FindSet() then
            repeat
                Contract.Reset();
                Contract.SetRange("Customer No.", Customer."No.");
                Contract.SetFilter("Vehicle Line Count", '>%1', 0);
                CustContracts := Contract.Count();
                if CustContracts = 0 then
                    continue;

                CustToDelete := CustContracts - 1;
                CustTotal += CustContracts;
                GrandDelete += CustToDelete;
                GrandTotal += CustContracts;

                Report += StrSubstNo('%1 (%2): %3 contrato(s) -> 1, %4 apagado(s); ',
                    Customer."No.", Customer.Name, CustContracts, CustToDelete);
            until Customer.Next() = 0;

        Line.Reset();
        Report := StrSubstNo('RESUMO: %1 contratos -> %2 apagados, %3 linhas ja existentes | ',
            GrandTotal, GrandDelete, Line.Count()) + Report;
        exit(Report);
    end;
}
