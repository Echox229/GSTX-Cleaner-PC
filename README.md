# GSTX Cleaner PC

App de limpeza e manutenção para Windows, feito em **PowerShell + WPF**, com interface roxa escura e janela própria (sem PowerShell aparecendo ao fundo).

> by: gustaa

## O que ele faz

- Você escolhe quais etapas quer rodar, usando chaves deslizantes
- Limpeza de arquivos desnecessários, com **lista para revisar antes de apagar**
- Desinstalador de apps
- Detecção de programas suspeitos
- Atualização de programas via `winget`
- Verificação de espaço em disco, saúde do disco e bateria
- Check-up de segurança
- Modo Performance
- Correção de problemas de internet e reparos do sistema
- Gráfico de **antes e depois** do espaço liberado
- Opção de notificar, desligar ou reiniciar o PC ao final
- Botão para cancelar a execução

## Requisitos

- Windows 10 ou 11
- PowerShell 5.1 (já vem no Windows)
- `winget` instalado (para a etapa de atualizações)
- Permissão de administrador para algumas etapas

## Como usar

1. Baixe ou clone este repositório.
2. Dê dois cliques em `Iniciar-Varredura.vbs`.
3. Escolha as etapas, revise o que será apagado e clique para iniciar.

Se o Windows bloquear a execução dos scripts, abra o PowerShell na pasta e rode:

```powershell
Unblock-File .\*.ps1
```

## Aviso

Este app apaga arquivos e desinstala programas. **Sempre revise a lista antes de confirmar.** Use por sua conta e risco.

## Licença

[MIT](LICENSE)
