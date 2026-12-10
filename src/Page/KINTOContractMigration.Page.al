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
                field(AlreadyMigrated; MigratedCount)
                {
                    ApplicationArea = All;
                    Caption = 'Já migrados (com linha)';
                }
                field(Pending; PendingCount)
                {
                    ApplicationArea = All;
                    Caption = 'Pendentes de migração';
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
                    CurrPage.Update(false);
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
                    if not Confirm(MigrateQst, false, StrSubstNo('%1 contrato(s) sem linha de veículo serão convertidos. Nada é apagado; os campos da cabeça permanecem.', PendingCount)) then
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
        LineCount: Integer;
        PendingFilter: Boolean;
        ExplanationTxt: Text;
        NothingToDoMsg: Label 'Todos os contratos já possuem linha de veículo. Nada a migrar.';
        MigrateQst: Label 'Confirma a migração?';
        DoneMsg: Label 'Migração concluída: %1 linha(s) de veículo criada(s).';

    trigger OnOpenPage()
    begin
        ExplanationTxt :=
            'Para cada contrato que ainda tem o veículo na cabeça, cria a linha de veículo correspondente ' +
            'com a mesma vigência, valores e status. Contratos que já têm linha são ignorados, então a ' +
            'migração pode ser executada mais de uma vez sem duplicar. Nada é apagado: os campos de veículo ' +
            'da cabeça continuam preenchidos para manter relatórios e a API funcionando.';
        CalcCounters();
    end;

    local procedure CalcCounters()
    var
        Contract: Record "KINTO Vehicle Contract";
        Line: Record "KINTO Contract Vehicle Line";
    begin
        ContractCount := 0;
        MigratedCount := 0;
        PendingCount := 0;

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

        Line.Reset();
        LineCount := Line.Count();
    end;
}
