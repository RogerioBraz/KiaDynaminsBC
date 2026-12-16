codeunit 50361 "KINTO Test Suite"
{
    // Testes de regra de negocio do ciclo do contrato.
    //
    // Sem dependencia externa (Library Assert / Test Runner nao estao no
    // cache de pacotes): as verificacoes sao locais e a suite roda pela
    // pagina KINTO Test Runner, que mostra o resultado na tela.
    //
    // Cobre as 4 regras que mais mudaram e que mais doem se quebrarem:
    //   1. ativacao com N veiculos
    //   2. encerramento de UM veiculo nao encerra os outros
    //   3. extensao exige data posterior a atual
    //   4. clausula obrigatoria pendente bloqueia a ativacao

    Subtype = Test;

    var
        Failures: Text;

    trigger OnRun()
    begin
        RunAll();
    end;

    procedure RunAll(): Text
    begin
        Failures := '';
        TestActivateWithTwoVehicles();
        TestTerminateOneKeepsOther();
        TestExtendRejectsEarlierDate();
        TestActivationBlockedByPendingClause();
        TestMasterVersionChain();
        exit(Failures);
    end;

    // ---------------------------------------------------------------
    // 1. contrato com 2 veiculos ativa os dois
    // ---------------------------------------------------------------
    procedure TestActivateWithTwoVehicles()
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ContractNo: Code[20];
    begin
        ContractNo := CreateContractWithVehicles(2);
        Contract.Get(ContractNo);
        Contract.Activate();

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        AssertEquals(2, Line.Count(), 'ActivateWithTwoVehicles: as 2 linhas deveriam ficar ativas');

        Contract.Get(ContractNo);
        AssertEquals(Contract.Status::Active, Contract.Status, 'ActivateWithTwoVehicles: cabeca deveria ficar Active');
        Cleanup(ContractNo);
    end;

    // ---------------------------------------------------------------
    // 2. encerrar UM veiculo mantem os outros ativos (D5 PP-01)
    // ---------------------------------------------------------------
    procedure TestTerminateOneKeepsOther()
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ContractNo: Code[20];
    begin
        ContractNo := CreateContractWithVehicles(2);
        Contract.Get(ContractNo);
        Contract.Activate();

        // encerra SO a primeira linha
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        if not Line.FindFirst() then begin
            AssertTrue(false, 'TerminateOneKeepsOther: nenhuma linha ativa para encerrar');
            exit;
        end;
        Mgt.TerminateLine(Line, WorkDate(), Line."Termination Type"::"Early Cancellation");

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        Line.SetRange("Line Status", Line."Line Status"::Active);
        AssertEquals(1, Line.Count(), 'TerminateOneKeepsOther: deveria sobrar 1 veiculo ativo');

        Contract.Get(ContractNo);
        AssertTrue(Contract.Status <> Contract.Status::Terminated,
            'TerminateOneKeepsOther: contrato NAO deveria encerrar com veiculo ativo');
        Cleanup(ContractNo);
    end;

    // ---------------------------------------------------------------
    // 3. extensao para data anterior a atual e recusada
    // ---------------------------------------------------------------
    procedure TestExtendRejectsEarlierDate()
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Mgt: Codeunit "KINTO Contract Vehicle Mgt";
        ContractNo: Code[20];
        Recusou: Boolean;
    begin
        ContractNo := CreateContractWithVehicles(1);
        Contract.Get(ContractNo);
        Contract.Activate();

        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if not Line.FindFirst() then begin
            AssertTrue(false, 'ExtendRejectsEarlierDate: contrato sem linha');
            exit;
        end;

        Recusou := false;
        asserterror Mgt.ExtendLine(Line, CalcDate('<-1M>', Line."Current End Date"), false);
        Recusou := true;

        if not Recusou then
            AssertTrue(false, 'ExtendRejectsEarlierDate: aceitou data anterior ao fim atual');
        Cleanup(ContractNo);
    end;

    // ---------------------------------------------------------------
    // 4. clausula obrigatoria pendente bloqueia a ativacao
    // ---------------------------------------------------------------
    procedure TestActivationBlockedByPendingClause()
    var
        Contract: Record "KINTO Vehicle Contract";
        Clause: Record "KINTO Contract Clause";
        ContractNo: Code[20];
        Bloqueou: Boolean;
    begin
        // garante uma clausula obrigatoria
        Clause.Reset();
        Clause.SetRange("Is Mandatory", true);
        if Clause.IsEmpty() then begin
            // sem clausula obrigatoria no ambiente: o teste nao se aplica
            exit;
        end;

        ContractNo := CreateContractWithVehicles(1, false);
        Contract.Get(ContractNo);
        Bloqueou := false;
        asserterror Contract.Activate();
        Bloqueou := true;

        if not Bloqueou then
            AssertTrue(false, 'ActivationBlockedByPendingClause: ativou com clausula obrigatoria pendente');
        Cleanup(ContractNo);
    end;

    // ---------------------------------------------------------------
    // 5. master contract -> versao -> contrato (KIN003, 4 camadas)
    // ---------------------------------------------------------------
    procedure TestMasterVersionChain()
    var
        Master: Record "KINTO Master Contract";
        Version: Record "KINTO Master Contract Version";
        Contract: Record "KINTO Vehicle Contract";
        Cust: Record Customer;
    begin
        Cust.Reset();
        if not Cust.FindFirst() then
            exit;   // sem cliente no ambiente: teste nao se aplica

        Master.Init();
        Master."Customer No." := Cust."No.";
        Master."Country Code" := 'BR';
        Master.Insert(true);

        AssertTrue(Master."Master No." <> '', 'MasterVersionChain: master sem numero');

        // versao 1 automatica no create
        Master.CreateVersion('Termos iniciais');
        AssertEquals(1, Master."Current Version No.", 'MasterVersionChain: versao deveria ser 1');

        Master.CreateVersion('Mudanca da taxa KINTO');
        AssertEquals(2, Master."Current Version No.", 'MasterVersionChain: versao deveria ser 2');

        Version.Reset();
        Version.SetRange("Master No.", Master."Master No.");
        AssertEquals(2, Version.Count(), 'MasterVersionChain: deveria ter 2 versoes');

        // contrato aponta para a versao em vigor
        Contract.Init();
        Contract."Customer No." := Cust."No.";
        Contract."Master No." := Master."Master No.";
        Contract."Master Version No." := Master."Current Version No.";
        Contract.Insert(true);
        AssertEquals(2, Contract."Master Version No.", 'MasterVersionChain: contrato deveria fixar a versao 2');

        // limpa
        Contract.Delete(true);
        Version.Reset();
        Version.SetRange("Master No.", Master."Master No.");
        if not Version.IsEmpty() then
            Version.DeleteAll();
        Master.Delete(true);
    end;

    // ===============================================================
    // APOIO
    // ===============================================================

    // Cria contrato ativo via cotacao (caminho real) e divide em N linhas.
    local procedure CreateContractWithVehicles(VehicleCount: Integer): Code[20]
    begin
        exit(CreateContractWithVehicles(VehicleCount, true));
    end;

    local procedure CreateContractWithVehicles(VehicleCount: Integer; AcceptClauses: Boolean): Code[20]
    var
        Seed: Codeunit "KINTO Demo Data Seed";
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Vehicle: Record "KINTO Inventory Vehicle";
        ContractNo: Code[20];
        i: Integer;
        NextLineNo: Integer;
    begin
        ContractNo := Seed.CreateActiveContract('BR', 24, 1500, 3.4);
        Contract.Get(ContractNo);

        // a primeira linha ja existe; cria as demais se preciso
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        NextLineNo := 20000;
        while Line.Count() < VehicleCount do begin
            Vehicle.Reset();
            Vehicle.SetRange(Status, Vehicle.Status::Available);
            if not Vehicle.FindFirst() then
                break;
            Line.Init();
            Line."Contract No." := ContractNo;
            Line."Line No." := NextLineNo;
            Line."Vehicle No." := Vehicle."Vehicle No.";
            Line."Start Date" := WorkDate();
            Line."Contract Term (Months)" := 24;
            Line."Current End Date" := CalcDate('<+24M>', WorkDate());
            Line."Line Status" := Line."Line Status"::Draft;
            Line.Insert(true);
            NextLineNo += 10000;
            Line.Reset();
            Line.SetRange("Contract No.", ContractNo);
        end;

        // deixa tudo em Draft para o teste controlar a ativacao
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if Line.FindSet() then
            repeat
                if Line."Line Status" <> Line."Line Status"::Draft then begin
                    Line."Line Status" := Line."Line Status"::Draft;
                    Line.Modify(true);
                end;
            until Line.Next() = 0;
        Contract.Get(ContractNo);
        if Contract.Status = Contract.Status::Active then begin
            Contract.Status := Contract.Status::Draft;
            Contract.Modify(true);
        end;

        // aceita as clausulas por padrao; o teste 4 pede PENDENTE
        if AcceptClauses then
            AcceptAllClauses(ContractNo);
        exit(ContractNo);
    end;

    local procedure AcceptAllClauses(ContractNo: Code[20])
    var
        ClauseMgt: Codeunit "KINTO Contract Clause Mgt";
        Link: Record "KINTO Contract Clause Link";
    begin
        ClauseMgt.AddMandatoryClauses(ContractNo);
        Link.Reset();
        Link.SetRange("Contract No.", ContractNo);
        if Link.FindSet() then
            repeat
                Link.Accepted := true;
                Link."Accepted Date" := WorkDate();
                Link."Accepted By" := 'TEST';
                Link.Modify(true);
            until Link.Next() = 0;
    end;

    local procedure Cleanup(ContractNo: Code[20])
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
        Link: Record "KINTO Contract Clause Link";
    begin
        if not Contract.Get(ContractNo) then
            exit;
        Link.Reset();
        Link.SetRange("Contract No.", ContractNo);
        if not Link.IsEmpty() then
            Link.DeleteAll();
        Line.Reset();
        Line.SetRange("Contract No.", ContractNo);
        if not Line.IsEmpty() then
            Line.DeleteAll();
        Contract.Delete(true);
    end;

    local procedure AssertTrue(Value: Boolean; Msg: Text)
    begin
        if not Value then
            Failures += Msg + ' | ';
    end;

    local procedure AssertEquals(Expected: Variant; Actual: Variant; Msg: Text)
    begin
        if Format(Expected) <> Format(Actual) then
            Failures += StrSubstNo('%1 (esperado %2, obtido %3) | ',
                Msg, Format(Expected), Format(Actual));
    end;
}
