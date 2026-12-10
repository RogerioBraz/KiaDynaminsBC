page 50333 "KINTO Contract Migration"
{
    Caption = 'Contract Migration to Vehicle Lines';
    PageType = Card;
    SourceTable = "KINTO Country Setup";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = Administration;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    Permissions = tabledata "KINTO Country Setup" = R,
                  tabledata "KINTO Vehicle Contract" = R,
                  tabledata "KINTO Contract Vehicle Line" = RIMD,
                  tabledata "KINTO Inventory Vehicle" = RM;

    // ============================================================
    // MIGRACAO 1:1 -> 1:N DOS CONTRATOS
    //
    // Ate a 1.3.0.0 o contrato tinha UM veiculo na cabeca. A partir dela
    // o contrato tem N linhas (KINTO Contract Vehicle Line). Esta pagina
    // converte os contratos antigos: para cada contrato com veiculo na
    // cabeca e nenhuma linha, cria a linha correspondente.
    //
    // E IDEMPOTENTE: contrato que ja tem linha e ignorado. Pode rodar
    // quantas vezes quiser, e pode ser rodada de novo depois que novos
    // contratos forem criados pelo caminho antigo.
    //
    // Nao apaga nem altera nada na cabeca — os campos de veiculo
    // continuam preenchidos para nao quebrar relatorios e a API.
    // ============================================================

    layout
    {
        area(Content)
        {
            group(Status)
            {
                Caption = 'Situação da migração';

                field(TotalContracts; ContractCount)
                {
                    ApplicationArea = All;
                    Caption = 'Contratos com veículo';
                }
                field(TotalCustomers; CustomerCount)
                {
                    ApplicationArea = All;
                    Caption = 'Clientes com contrato';
                }
                field(AlreadyMigrated; MigratedCount)
                {
                    ApplicationArea = All;
                    Caption = 'Contratos já com linha';
                }
                field(Pending; PendingCount)
                {
                    ApplicationArea = All;
                    Caption = 'Contratos a consolidar';
                }
                field(ToDelete; DeleteCount)
                {
                    ApplicationArea = All;
                    Caption = 'Serão apagados (mesmo cliente)';
                }
                field(TotalLines; LineCount)
                {
                    ApplicationArea = All;
                    Caption = 'Linhas de veículo na base';
                }
            }
            group(Info)
            {
                Caption = 'Como funciona';
                field(Warning; WarningTxt)
                {
                    ApplicationArea = All;
                    Caption = 'Atenção';
                    MultiLine = true;
                    Editable = false;
                    ShowMandatory = false;
                    Style = Attention;
                }
                field(Explanation; ExplanationTxt)
                {
                    ApplicationArea = All;
                    MultiLine = true;
                    Editable = false;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                Caption = 'Atualizar números';
                ApplicationArea = All;
                Image = Refresh;
                trigger OnAction()
                begin
                    CalcCounters();
                    SetWarning();
                    CurrPage.Update(false);
                end;
            }
            action(Simulate)
            {
                Caption = 'Simular consolidação';
                ApplicationArea = All;
                Image = Report;
                trigger OnAction()
                var
                    Dist: Codeunit "KINTO Contract Demo Distribute";
                begin
                    Message('%1', Dist.SimulateConsolidation());
                end;
            }
            action(DistributeDemo)
            {
                Caption = 'Distribuir contratos entre 3 clientes';
                ApplicationArea = All;
                Image = Share;
                trigger OnAction()
                var
                    Dist: Codeunit "KINTO Contract Demo Distribute";
                    C1: Code[20];
                    C2: Code[20];
                    C3: Code[20];
                    Moved: Integer;
                begin
                    if not Confirm(DistributeQst, false) then
                        exit;
                    Dist.DistributeContracts(C1, C2, C3);
                    CalcCounters();
                    SetWarning();
                    CurrPage.Update(false);
                    Message(DistributeDoneMsg, C1, C2, C3, CustomerCount);
                end;
            }
            action(RunMigration)
            {
                Caption = 'Migrar contratos pendentes';
                ApplicationArea = All;
                Image = Move;
                trigger OnAction()
                var
                    Mgt: Codeunit "KINTO Contract Vehicle Mgt";
                    Created: Integer;
                begin
                    CalcCounters();
                    if PendingCount = 0 then begin
                        Message(NothingToDoMsg);
                        exit;
                    end;
                    // TRAVA (29/10): com poucos clientes e muitos contratos, a
                    // base e de DEMONSTRACAO (o seed cria 1374 contratos no mesmo
                    // "Cliente Demo KINTO"). Consolidar por cliente apagaria
                    // 1373 contratos de uma vez e destruiria a demo.
                    if (CustomerCount <= 2) and (PendingCount > 10) then begin
                        Error(BlockedDemoErr, CustomerCount, PendingCount);
                    end;

                    if not Confirm(MigrateQst, false, StrSubstNo(
                        '%1 contrato(s) serão consolidados por cliente e %2 contrato(s) duplicado(s) serão APAGADOS.\n\nOs veículos de todos os contratos do cliente passam para o primeiro contrato (ativo mais antigo) como linhas. Cobranças, sinistros, multas, downtimes e devoluções são repontados para o contrato que fica — nada de histórico é perdido.',
                        PendingCount, DeleteCount)) then
                        exit;
                    if not Confirm(DoubleCheckQst, false, StrSubstNo(
                        'ÚLTIMA CONFIRMAÇÃO.\n\nSerão apagados %1 contratos. Esta operação NÃO tem desfazer.\n\nConfirma?', DeleteCount)) then
                        exit;

                    Created := Mgt.MigrateExistingContracts();
                    CalcCounters();
                    CurrPage.Update(false);
                    Message(DoneMsg, Created);
                end;
            }
            action(ShowContractsWithoutLines)
            {
                Caption = 'Ver contratos pendentes';
                ApplicationArea = All;
                Image = List;
                trigger OnAction()
                begin
                    PendingFilter := true;
                    Page.Run(Page::"KINTO Contract Migration List", Rec);
                end;
            }
        }
    }

    var
        ContractCount: Integer;
        MigratedCount: Integer;
        PendingCount: Integer;
        CustomerCount: Integer;
        DeleteCount: Integer;
        LineCount: Integer;
        PendingFilter: Boolean;
        ExplanationTxt: Text;
        WarningTxt: Text;
        NothingToDoMsg: Label 'Todos os contratos já possuem linha de veículo. Nada a migrar.';
        MigrateQst: Label 'Confirma a migração?';
        BlockedDemoErr: Label 'Migração bloqueada.\n\nA base tem %1 cliente(s) para %2 contratos pendentes — isso é uma carga de demonstração (todos os contratos pertencem ao mesmo cliente de teste). Consolidar apagaria praticamente todos os contratos de uma vez.\n\nPara consolidar de verdade, a base precisa de contratos de clientes diferentes.', Comment = '%1 = clientes, %2 = contratos pendentes';
        DoubleCheckQst: Label 'Confirma a exclusão definitiva?';
        DistributeQst: Label 'Isto vai REDISTRIBUIR o cliente de todos os contratos entre 3 clientes de demonstração (KINTO DEMO A/B/C). Serve para testar a consolidação. Não use em base real. Confirma?';
        DistributeDoneMsg: Label 'Contratos redistribuídos. Clientes: %1, %2, %3. Agora a base tem %4 cliente(s) com contrato.';
        DoneMsg: Label 'Migração concluída: %1 linha(s) de veículo criada(s).';

    trigger OnOpenPage()
    begin
        ExplanationTxt :=
            'Consolida por CLIENTE: todos os contratos de um mesmo cliente passam a ser UM contrato com ' +
            'uma linha por veículo. O contrato que fica é o ativo mais antigo (ou o de menor número se ' +
            'nenhum estiver ativo). Os demais são apagados DEPOIS de terem as filhas repontadas ' +
            '(cobrança, sinistro, multa, downtime, devolução, movimentação de frota, seguro, SLA). ' +
            'Registros cuja chave já existe no contrato principal não são duplicados e a quantidade é ' +
            'informada. Pode ser executada mais de uma vez sem efeito colateral.';
        CalcCounters();
    end;

    // Quantos contratos seriam apagados: para cada cliente com mais de um
    // contrato, todos menos o principal.
    local procedure CalcDeleteCount(): Integer
    var
        Customer: Record Customer;
        Contract: Record "KINTO Vehicle Contract";
        Total: Integer;
    begin
        Customer.Reset();
        if Customer.FindSet() then
            repeat
                Contract.Reset();
                Contract.SetRange("Customer No.", Customer."No.");
                Contract.SetFilter("Vehicle No.", '<>%1', '');
                if Contract.Count() > 1 then
                    Total += Contract.Count() - 1;
            until Customer.Next() = 0;
        exit(Total);
    end;

    local procedure CountDistinctCustomers(): Integer
    var
        Contract: Record "KINTO Vehicle Contract";
        Seen: Dictionary of [Code[20], Boolean];
        CustKey: Code[20];
    begin
        Contract.Reset();
        Contract.SetFilter("Vehicle No.", '<>%1', '');
        if Contract.FindSet() then
            repeat
                CustKey := Contract."Customer No.";
                if not Seen.ContainsKey(CustKey) then
                    Seen.Add(CustKey, true);
            until Contract.Next() = 0;
        exit(Seen.Count);
    end;

    local procedure SetWarning()
    begin
        WarningTxt := '';
        if (CustomerCount <= 2) and (PendingCount > 10) then
            WarningTxt := StrSubstNo(
                'BLOQUEADO: %1 cliente(s) para %2 contratos pendentes. Esta base é de demonstração ' +
                '(todos os contratos no mesmo cliente de teste). Rodar assim apagaria %3 contratos. ' +
                'A consolidação por cliente só faz sentido com contratos de clientes diferentes.',
                CustomerCount, PendingCount, DeleteCount);
    end;

    local procedure CalcCounters()
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
    begin
        ContractCount := 0;
        MigratedCount := 0;
        PendingCount := 0;
        CustomerCount := 0;
        DeleteCount := 0;

        // conta pelos FlowFields — sem loop, escala com a base
        Contract.Reset();
        Contract.SetFilter("Vehicle No.", '<>%1', '');
        ContractCount := Contract.Count();

        Contract.Reset();
        Contract.SetFilter("Vehicle No.", '<>%1', '');
        Contract.SetFilter("Vehicle Line Count", '>=%1', 1);
        MigratedCount := Contract.Count();

        Contract.Reset();
        Contract.SetFilter("Vehicle No.", '<>%1', '');
        Contract.SetRange("Vehicle Line Count", 0);
        PendingCount := Contract.Count();

        // clientes distintos com contrato
        CustomerCount := CountDistinctCustomers();

        // contratos que serao apagados = total do cliente menos 1, somado
        DeleteCount := CalcDeleteCount();

        Line.Reset();
        LineCount := Line.Count();
    end;
}
