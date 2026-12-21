// Importa a tabela de preços de medicamentos da CMED/ANVISA (dados abertos) para public.tbl_medicamentos_cmed.
//
// Uso:
//   dotnet run --project tools/ImportaCmed                  baixa o CSV da ANVISA
//   dotnet run --project tools/ImportaCmed -- arquivo.csv   usa um CSV já baixado
//
// Variáveis de ambiente:
//   SUPABASE_DB_URL  obrigatória: conexão com o banco (URI postgresql://... ou formato Npgsql)
//   CMED_CSV_URL     opcional: outro endereço para o CSV

using System.Text;
using System.Text.RegularExpressions;
using Npgsql;
using NpgsqlTypes;

const string UrlPadrao = "https://dados.anvisa.gov.br/dados/TA_PRECO_MEDICAMENTO.csv";

// Abaixo disso o arquivo veio quebrado ou incompleto: não mexe no banco.
const int MinimoDeLinhas = 10_000;

var conexao = Environment.GetEnvironmentVariable("SUPABASE_DB_URL");
if (string.IsNullOrWhiteSpace(conexao))
{
    Console.Error.WriteLine("Defina a variável SUPABASE_DB_URL.");
    return 1;
}

string texto;
if (args.Length > 0)
{
    Console.WriteLine($"Lendo {args[0]}...");
    texto = await File.ReadAllTextAsync(args[0], Encoding.UTF8);
}
else
{
    var url = Environment.GetEnvironmentVariable("CMED_CSV_URL") ?? UrlPadrao;
    Console.WriteLine($"Baixando {url}...");
    using var http = new HttpClient { Timeout = TimeSpan.FromMinutes(5) };
    var bytes = await http.GetByteArrayAsync(url);
    using var leitor = new StreamReader(new MemoryStream(bytes), Encoding.UTF8, detectEncodingFromByteOrderMarks: true);
    texto = await leitor.ReadToEndAsync();
}

var linhas = LerCsv(texto.TrimStart('\uFEFF'));
if (linhas.Count < 2)
{
    Console.Error.WriteLine("O CSV veio vazio.");
    return 1;
}

var cabecalho = linhas[0].Select(c => c.Trim().Normalize(NormalizationForm.FormC)).ToArray();
int Coluna(string nome)
{
    var indice = Array.IndexOf(cabecalho, nome.Normalize(NormalizationForm.FormC));
    if (indice < 0)
        throw new InvalidOperationException($"Coluna \"{nome}\" não encontrada no CSV. A ANVISA pode ter mudado o formato.");
    return indice;
}

var colGgrem = Coluna("CÓDIGO GGREM");
var colEans = new[] { Coluna("EAN 1"), Coluna("EAN 2"), Coluna("EAN 3") };
var colProduto = Coluna("PRODUTO");
var colSubstancia = Coluna("SUBSTÂNCIA");
var colApresentacao = Coluna("APRESENTAÇÃO");
var colLaboratorio = Coluna("LABORATÓRIO");
var colRegistro = Coluna("REGISTRO");
var colClasse = Coluna("CLASSE TERAPÊUTICA");
var colTipo = Coluna("TIPO DE PRODUTO (STATUS DO PRODUTO)");
var colTarja = Coluna("TARJA");
var colRestricao = Coluna("RESTRIÇÃO HOSPITALAR");

// Por código GGREM: se vier repetido no arquivo, fica a última linha.
var medicamentos = new Dictionary<string, Medicamento>();
var ignoradas = 0;

foreach (var campos in linhas.Skip(1))
{
    if (campos.Length < cabecalho.Length)
    {
        ignoradas++;
        continue;
    }

    var ggrem = Texto(campos[colGgrem]);
    var produto = Texto(campos[colProduto]);
    var substancia = Texto(campos[colSubstancia]);
    var apresentacao = Texto(campos[colApresentacao]);
    var laboratorio = Texto(campos[colLaboratorio]);
    if (ggrem is null || produto is null || substancia is null || apresentacao is null || laboratorio is null)
    {
        ignoradas++;
        continue;
    }

    var eans = colEans
        .Select(c => campos[c].Trim())
        .Where(e => Regex.IsMatch(e, @"^\d{8,14}$"))
        .Distinct()
        .ToArray();

    medicamentos[ggrem] = new Medicamento(
        ggrem,
        eans,
        produto,
        substancia,
        apresentacao,
        laboratorio,
        Texto(campos[colRegistro]),
        Texto(campos[colClasse]),
        Texto(campos[colTipo]),
        Texto(campos[colTarja]),
        Texto(campos[colRestricao]) == "Sim");
}

Console.WriteLine($"Linhas lidas: {linhas.Count - 1}. Válidas: {medicamentos.Count}. Ignoradas: {ignoradas}.");

if (medicamentos.Count < MinimoDeLinhas)
{
    Console.Error.WriteLine($"Só {medicamentos.Count} medicamentos válidos (mínimo {MinimoDeLinhas}). Banco não foi alterado.");
    return 1;
}

await using var con = new NpgsqlConnection(ConverterConexao(conexao));
await con.OpenAsync();
await using var tx = await con.BeginTransactionAsync();

await Executar("create temp table cmed_import (like public.tbl_medicamentos_cmed including defaults) on commit drop");

await using (var copia = await con.BeginBinaryImportAsync(
    """
    copy cmed_import (cd_ggrem, cd_ean, ds_produto, ds_substancia, ds_apresentacao, nm_laboratorio,
                      cd_registro, ds_classe_terapeutica, ds_tipo_produto, ds_tarja, fl_restricao_hospitalar)
    from stdin (format binary)
    """))
{
    foreach (var m in medicamentos.Values)
    {
        await copia.StartRowAsync();
        await copia.WriteAsync(m.CodigoGgrem, NpgsqlDbType.Text);
        await copia.WriteAsync(m.Eans, NpgsqlDbType.Array | NpgsqlDbType.Text);
        await copia.WriteAsync(m.Produto, NpgsqlDbType.Text);
        await copia.WriteAsync(m.Substancia, NpgsqlDbType.Text);
        await copia.WriteAsync(m.Apresentacao, NpgsqlDbType.Text);
        await copia.WriteAsync(m.Laboratorio, NpgsqlDbType.Text);
        await EscreverOuNulo(copia, m.Registro);
        await EscreverOuNulo(copia, m.ClasseTerapeutica);
        await EscreverOuNulo(copia, m.TipoProduto);
        await EscreverOuNulo(copia, m.Tarja);
        await copia.WriteAsync(m.RestricaoHospitalar, NpgsqlDbType.Boolean);
    }
    await copia.CompleteAsync();
}

// Só regrava o que mudou, para dt_atualizado_em mostrar quando o medicamento mudou de fato na ANVISA.
var gravados = await Executar(
    """
    insert into public.tbl_medicamentos_cmed as t
      (cd_ggrem, cd_ean, ds_produto, ds_substancia, ds_apresentacao, nm_laboratorio,
       cd_registro, ds_classe_terapeutica, ds_tipo_produto, ds_tarja, fl_restricao_hospitalar)
    select cd_ggrem, cd_ean, ds_produto, ds_substancia, ds_apresentacao, nm_laboratorio,
           cd_registro, ds_classe_terapeutica, ds_tipo_produto, ds_tarja, fl_restricao_hospitalar
    from cmed_import
    on conflict (cd_ggrem) do update set
      cd_ean = excluded.cd_ean,
      ds_produto = excluded.ds_produto,
      ds_substancia = excluded.ds_substancia,
      ds_apresentacao = excluded.ds_apresentacao,
      nm_laboratorio = excluded.nm_laboratorio,
      cd_registro = excluded.cd_registro,
      ds_classe_terapeutica = excluded.ds_classe_terapeutica,
      ds_tipo_produto = excluded.ds_tipo_produto,
      ds_tarja = excluded.ds_tarja,
      fl_restricao_hospitalar = excluded.fl_restricao_hospitalar
    where (t.cd_ean, t.ds_produto, t.ds_substancia, t.ds_apresentacao, t.nm_laboratorio, t.cd_registro,
           t.ds_classe_terapeutica, t.ds_tipo_produto, t.ds_tarja, t.fl_restricao_hospitalar)
          is distinct from
          (excluded.cd_ean, excluded.ds_produto, excluded.ds_substancia, excluded.ds_apresentacao,
           excluded.nm_laboratorio, excluded.cd_registro, excluded.ds_classe_terapeutica,
           excluded.ds_tipo_produto, excluded.ds_tarja, excluded.fl_restricao_hospitalar)
    """);

// Remédio que saiu da tabela da ANVISA sai daqui também.
var removidos = await Executar(
    """
    delete from public.tbl_medicamentos_cmed m
    where not exists (select 1 from cmed_import i where i.cd_ggrem = m.cd_ggrem)
    """);

await tx.CommitAsync();

Console.WriteLine($"Medicamentos novos ou alterados: {gravados}. Removidos: {removidos}.");
return 0;

async Task<int> Executar(string sql)
{
    await using var cmd = new NpgsqlCommand(sql, con, tx) { CommandTimeout = 300 };
    return await cmd.ExecuteNonQueryAsync();
}

static Task EscreverOuNulo(NpgsqlBinaryImporter copia, string? valor) =>
    valor is null ? copia.WriteNullAsync() : copia.WriteAsync(valor, NpgsqlDbType.Text);

// Junta espaços e quebras de linha; "-" e "- (*)" são campos vazios no arquivo da ANVISA.
static string? Texto(string valor)
{
    var limpo = Regex.Replace(valor, @"\s+", " ").Trim();
    return limpo is "" or "-" or "- (*)" ? null : limpo;
}

// CSV separado por ";", com aspas em volta de campos que têm ";" ou quebra de linha.
static List<string[]> LerCsv(string texto)
{
    var linhas = new List<string[]>();
    var campos = new List<string>();
    var atual = new StringBuilder();
    var entreAspas = false;

    for (var i = 0; i < texto.Length; i++)
    {
        var c = texto[i];
        if (entreAspas)
        {
            if (c != '"')
                atual.Append(c);
            else if (i + 1 < texto.Length && texto[i + 1] == '"')
            {
                atual.Append('"');
                i++;
            }
            else
                entreAspas = false;
        }
        else if (c == '"')
            entreAspas = true;
        else if (c == ';')
        {
            campos.Add(atual.ToString());
            atual.Clear();
        }
        else if (c == '\n')
        {
            campos.Add(atual.ToString());
            atual.Clear();
            linhas.Add([.. campos]);
            campos.Clear();
        }
        else if (c != '\r')
            atual.Append(c);
    }

    if (atual.Length > 0 || campos.Count > 0)
    {
        campos.Add(atual.ToString());
        linhas.Add([.. campos]);
    }

    return linhas;
}

// O Supabase mostra a conexão como URI (postgresql://usuario:senha@host:porta/banco); o Npgsql não lê URI.
static string ConverterConexao(string valor)
{
    if (!valor.StartsWith("postgres://") && !valor.StartsWith("postgresql://"))
        return valor;

    var uri = new Uri(valor);
    var usuario = uri.UserInfo.Split(':', 2);
    var banco = uri.AbsolutePath.Trim('/');

    return new NpgsqlConnectionStringBuilder
    {
        Host = uri.Host,
        Port = uri.Port > 0 ? uri.Port : 5432,
        Username = Uri.UnescapeDataString(usuario[0]),
        Password = usuario.Length > 1 ? Uri.UnescapeDataString(usuario[1]) : null,
        Database = banco.Length > 0 ? Uri.UnescapeDataString(banco) : "postgres",
    }.ConnectionString;
}

record Medicamento(
    string CodigoGgrem,
    string[] Eans,
    string Produto,
    string Substancia,
    string Apresentacao,
    string Laboratorio,
    string? Registro,
    string? ClasseTerapeutica,
    string? TipoProduto,
    string? Tarja,
    bool RestricaoHospitalar);
