page 50362 "KINTO Test Runner"
{
    Caption = 'KINTO Test Runner';
    PageType = Card;
    SourceTable = "KINTO Vehicle Contract";
    ApplicationArea = All;
    UsageCategory = Administration;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    // PageType = Card (nao StandardDialog) porque SO a Card mostra a secao
    // actions na faixa de opcoes. Na 1.5.1.0 a pagina era StandardDialog e o
    // botao "Run Tests" nunca renderizou — o Rogerio viu so OK/Cancelar.
    // A tabela de origem e so um hospedeiro: nada e gravado nela.

    layout
    {
        area(Content)
        {
            group(Result)
            {
                Caption = 'Result';
                field(Status; StatusTxt)
                {
                    ApplicationArea = All;
                    Editable = false;
                }
                field(Log; LogTxt)
                {
                    ApplicationArea = All;
                    Editable = false;
                    MultiLine = true;
                }
            }
            group(Info)
            {
                Caption = 'What is verified';
                field(Rules; RulesTxt)
                {
                    ApplicationArea = All;
                    Editable = false;
                    MultiLine = true;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RunAll)
            {
                Caption = 'Run All Tests';
                ApplicationArea = All;
                Image = Start;
                trigger OnAction()
                begin
                    RunSuite();
                    CurrPage.Update(false);
                end;
            }
            action(ClearResult)
            {
                Caption = 'Clear';
                ApplicationArea = All;
                Image = Delete;
                trigger OnAction()
                begin
                    StatusTxt := 'Not run yet';
                    LogTxt := '';
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    var
        Contract: Record "KINTO Vehicle Contract";
    begin
        // usa o primeiro contrato so para a pagina abrir em um registro
        if Rec.FindFirst() then;
        StatusTxt := 'Not run yet';
        RulesTxt := '1. activate contract with 2 vehicles' + '\' +
                    '2. terminate one vehicle keeps the other' + '\' +
                    '3. extension date earlier is rejected' + '\' +
                    '4. mandatory clause pending is counted' + '\' +
                    '5. master -> versions -> contract chain';
    end;

    local procedure RunSuite()
    var
        Suite: Codeunit "KINTO Test Suite";
        Falhas: Text;
    begin
        StatusTxt := 'Running...';
        LogTxt := '';
        Falhas := Suite.RunAll();
        if Falhas = '' then begin
            StatusTxt := 'PASS — all rules passed';
            LogTxt := 'No failure recorded.';
        end else begin
            StatusTxt := 'FAILED';
            LogTxt := CopyStr(Falhas, 1, 1024);
        end;
    end;

    var
        StatusTxt: Text[80];
        RulesTxt: Text[500];
        LogTxt: Text[1024];
}
