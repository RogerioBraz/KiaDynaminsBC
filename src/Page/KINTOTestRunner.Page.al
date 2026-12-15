page 50362 "KINTO Test Runner"
{
    Caption = 'Run KINTO Tests';
    PageType = StandardDialog;
    ApplicationArea = All;
    UsageCategory = Administration;

    // Executa a suite de regras de negocio e mostra o resultado na tela.
    // Existe porque Library Assert/Test Runner nao estao disponiveis no
    // ambiente de build deste app: assim a suite roda dentro do BC.

    layout
    {
        area(Content)
        {
            group(Result)
            {
                Caption = 'Test result';
                field(Status; StatusTxt)
                {
                    ApplicationArea = All;
                    Editable = false;
                    ShowMandatory = false;
                }
                field(Log; LogTxt)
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
            action(Run)
            {
                Caption = 'Run Tests';
                ApplicationArea = All;
                Image = Start;
                trigger OnAction()
                begin
                    RunSuite();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        StatusTxt := 'Not run yet';
    end;

    local procedure RunSuite()
    var
        Suite: Codeunit "KINTO Test Suite";
        Falhas: Text;
    begin
        StatusTxt := 'Running...';
        LogTxt := '';
        // A suite devolve o texto das falhas em vez de lancar erro: AL nao
        // tem try/catch, e asserterror invertido daria falso positivo.
        Falhas := Suite.RunAll();
        if Falhas = '' then begin
            StatusTxt := 'All tests passed';
            LogTxt := '4 regras verificadas: ativacao com N veiculos, encerramento parcial, ' +
                      'extensao com data anterior e clausula obrigatoria pendente.';
        end else begin
            StatusTxt := 'FAILED';
            LogTxt := CopyStr(Falhas, 1, 1024);
        end;
    end;

    var
        StatusTxt: Text[50];
        LogTxt: Text[1024];
}
