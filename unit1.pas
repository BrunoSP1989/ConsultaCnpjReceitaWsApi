unit Unit1;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  fphttpclient,    // Requisição HTTP
  fpjson,          // Biblioteca de JSON
  jsonparser,      // Conversor
  opensslsockets,  // Suporte HTTPS
  LCLIntf, LMessages, ExtCtrls,Clipbrd;

type

  { TForm1 }

  TForm1 = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    Image1: TImage;
    Label1: TLabel;
    Memo1: TMemo;
    procedure Button1Click(Sender: TObject);
    procedure Button2Click(Sender: TObject);
  private
    fRazao, fCNPJ, fEmail, fTelefone,fFantasia: string;
    function LerCampo(AObj: TJSONObject; const AKey: string): string;
    function MontarEndereco(AObj: TJSONObject): string;
  public

  end;

var
  Form1: TForm1;

implementation

{$R *.lfm}

{ TForm1 }

function TForm1.LerCampo(AObj: TJSONObject; const AKey: string): string;
var
  No: TJSONData;
begin
  Result := '';
  if not Assigned(AObj) then Exit;
  No := AObj.Find(AKey);
  if (No <> nil) and (No.JSONType <> jtNull) then
    Result := No.AsString;
end;

function TForm1.MontarEndereco(AObj: TJSONObject): string;
var
  S, Rua, Num, Bairro, Cidade, UF, CEP, Comp: string;
begin
  Rua    := LerCampo(AObj, 'logradouro');
  Num    := LerCampo(AObj, 'numero');
  Bairro := LerCampo(AObj, 'bairro');
  Cidade := LerCampo(AObj, 'municipio');
  UF     := LerCampo(AObj, 'uf');
  CEP    := LerCampo(AObj, 'cep');
  Comp   := LerCampo(AObj, 'complemento');

  S := Rua + ', ' + Num;
  if Comp <> '' then S := S + sLineBreak + 'Complemento: ' + Comp;
  S := S + sLineBreak + 'Bairro: ' + Bairro;
  S := S + sLineBreak + 'Cidade: ' + Cidade + '/' + UF;
  S := S + sLineBreak + 'CEP: ' + CEP;

  Result := S;
end;

procedure TForm1.Button1Click(Sender: TObject);
var
  Client: TFPHttpClient;
  Response: string;
  JSONData: TJSONData;
  CNPJObj, SimplesObj: TJSONObject;
  QSAArray: TJSONArray;
  CNPJLimpo, OptanteFormatado: string;
  i, j, Tentativa: Integer;
  Sucesso: Boolean;
  Atraso: Integer;
  Segundos: Integer;
begin
  // --- SEGURANÇA: Desativa o botão ---
  Button1.Enabled := False;
  Button2.Enabled:=False;
  Memo1.Lines.Clear;

  CNPJLimpo := '';
  for i := 1 to Length(Edit1.Text) do
    if Edit1.Text[i] in ['0'..'9'] then
    CNPJLimpo := CNPJLimpo + Edit1.Text[i];

  if Length(CNPJLimpo) <> 14 then
  begin
    ShowMessage('Digite os 14 números do CNPJ.');
    Button1.Enabled := True;
    Exit;
  end;

  Client := TFPHttpClient.Create(nil);
  Client.AllowRedirect := True;
  JSONData := nil;
  Sucesso := False;
  Atraso := 20000;

  try
    for Tentativa := 1 to 2 do
    begin
      try
        Memo1.Lines.Add('Consultando ReceitaWS');
        Response := Client.Get('https://receitaws.com.br/v1/cnpj/' + CNPJLimpo);
        Sucesso := True;
        Break;
      except
        on E: Exception do
        begin
          if (Client.ResponseStatusCode = 429) and (Tentativa < 2) then
          begin
            Segundos := Atraso div 1000;
            while Segundos > 0 do
            begin
              Memo1.Lines.Add('Limite atingido. Aguardando ' + IntToStr(Segundos) + 's...');
              Memo1.SelStart := Length(Memo1.Text);
              Application.ProcessMessages;
              Sleep(1000);
              Dec(Segundos);
            end;
          end
          else
          begin
            Memo1.Lines.Add('Erro: ' + E.Message);
            Break;
          end;
        end;
      end;
    end;

    if(Client.ResponseStatusCode = 400) then
    begin
      Memo1.Lines.Add('CNPJ Inválido');
      Exit;
      Edit1.Clear;
      Edit1.SetFocus;
    end;

    //if not Sucesso then
    //begin
    //  ShowMessage('Falha na requisição verifique o CNPJ.');
    //  Exit;
    //  Edit1.Clear;
    //  Edit1.SetFocus;
    //end;

    // --- PROCESSAMENTO DO JSON ---
    JSONData := GetJSON(Response);
    CNPJObj := TJSONObject(JSONData);

    fRazao    := LerCampo(CNPJObj, 'nome');
    fCNPJ     := LerCampo(CNPJObj, 'cnpj');
    fEmail    := LerCampo(CNPJObj, 'email');
    fTelefone := LerCampo(CNPJObj, 'telefone');
    fFantasia := LerCampo(CNPJObj,'fantasia');

    if LerCampo(CNPJObj, 'status') = 'ERROR' then
    begin
      Memo1.Lines.Add('Erro na API: ' + LerCampo(CNPJObj, 'message'));
      Exit;
    end;

    Memo1.Lines.Clear;
    Memo1.Lines.Add('=== DADOS DA EMPRESA ===');
    Memo1.Lines.Add('Razão Social: ' + LerCampo(CNPJObj, 'nome'));
    Memo1.Lines.Add('Fantasia: ' + LerCampo(CNPJObj,'fantasia'));
    Memo1.Lines.Add('CNPJ: ' + LerCampo(CNPJObj, 'cnpj'));
    Memo1.Lines.Add('Situação: ' + LerCampo(CNPJObj, 'situacao'));
    Memo1.Lines.Add('E-mail: ' + LerCampo(CNPJObj, 'email'));
    Memo1.Lines.Add('Telefone: ' + LerCampo(CNPJObj, 'telefone'));

    // --- TRATAMENTO DO SIMPLES NACIONAL (Conversão para SIM/NÃO) ---
    SimplesObj := CNPJObj.Find('simples') as TJSONObject;
    if Assigned(SimplesObj) then
    begin
      if SameText(LerCampo(SimplesObj, 'optante'), 'true') then
        OptanteFormatado := 'SIM'
      else
        OptanteFormatado := 'NÃO';
      Memo1.Lines.Add('Simples Nacional: ' + OptanteFormatado);
    end;

    // --- TRATAMENTO DO QSA (Apenas Nomes) ---
    QSAArray := CNPJObj.Find('qsa') as TJSONArray;
    if Assigned(QSAArray) and (QSAArray.Count > 0) then
    begin
      Memo1.Lines.Add('');
      Memo1.Lines.Add('=== QUADRO SOCIETÁRIO ===');
      for j := 0 to QSAArray.Count - 1 do
      begin
        Memo1.Lines.Add('- ' + LerCampo(QSAArray.Objects[j], 'nome'));
      end;
    end;

    Memo1.Lines.Add('');
    Memo1.Lines.Add('=== ENDEREÇO ===');
    Memo1.Lines.Add(MontarEndereco(CNPJObj));

  finally
    if Assigned(JSONData) then JSONData.Free;
    if Assigned(Client) then Client.Free;

    if not Application.Terminated then
    begin
      Button1.Enabled := True;
      Button2.Enabled := True;
      Edit1.Clear;
    end;
  end;
end;

procedure TForm1.Button2Click(Sender: TObject);
var
  TextoParaCopiar: string;
begin
  // Verifica se as variáveis estão preenchidas
  if fRazao = '' then
  begin
    ShowMessage('Não há dados para copiar. Realize uma consulta primeiro.');
    Button2.Enabled:=False;
    Exit;
  end;

  // Monta a string organizada
  TextoParaCopiar := 'Razão Social: ' + fRazao + sLineBreak +
                     'Fantasia: ' + fFantasia + sLineBreak +
                     'CNPJ: ' + fCNPJ + sLineBreak +
                     'E-mail: ' + fEmail + sLineBreak +
                     'Telefone: ' + fTelefone;

  // Copia para a área de transferência do Windows
  Clipboard.AsText := TextoParaCopiar;
end;

end.
