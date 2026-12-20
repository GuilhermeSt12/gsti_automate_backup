# GSTI Automate Backup (`v1.1.1`)

Script em Batch (`.cmd`) + `robocopy` para **backup pré-formatação** e **restauração pós-formatação** em máquinas Windows (Windows 10 e Windows 11).

## Notas de Atualização
- **v1.1.1:** Opção `[3]` alterada para executar `irm https://google.com | iex` via PowerShell.
- **v1.1.0:** Adicionada opção `[3] Abrir Google no navegador` no menu inicial.
- **v1.0.0:** Versão inicial com backup (`robocopy`), relatório do sistema, favoritos dos navegadores e restauração pós-formatação.

- **Execução como Administrador:** Solicita elevação (UAC) automaticamente.
- **Seletor gráfico de pastas:** Abre a janela nativa do Windows para escolher o destino (HD externo, pendrive ou pasta de rede), com opção de digitar caminhos UNC (`\\Servidor\Pasta`).
- **Organização automática:** Salva em `GSTI_<NOME_DO_PC>_<DATA_HORA>` e gera log completo (`Backup_Log_<PC>.txt`).
- **Sem problemas de permissão:** Usa `/COPY:DAT` (não copia SIDs/permissões NTFS antigas), permitindo mover os arquivos para qualquer HD ou PC sem *"Acesso Negado"*.
- **Rápido e limpo:** Ignora `AppData` e arquivos temporários, mas salva separadamente os **favoritos do Chrome, Edge e Brave**.
- **Relatório do sistema:** Gera `Relatorio_Sistema_<PC>.txt` com edição/build do Windows, chave OEM (BIOS/UEFI), status de ativação (`slmgr /dli`) e lista de softwares instalados.
- **Restauração pós-formatação:** Opção `[2]` no menu para restaurar pastas pessoais (mesmo se o nome do usuário novo for diferente), favoritos dos navegadores e pastas extras.

## Como usar

### Opção 1: Direto pelo PowerShell (via internet)
```powershell
irm https://raw.githubusercontent.com/GuilhermeSt12/gsti_automate_backup/main/Backup_Windows.cmd -o $env:TEMP\b.cmd; saps $env:TEMP\b.cmd -Verb RunAs
```

### Opção 2: Pendrive (Ventoy)
Copie o arquivo `Backup_Windows.cmd` para a partição de dados do seu pendrive Ventoy e execute com dois cliques na máquina do cliente.
