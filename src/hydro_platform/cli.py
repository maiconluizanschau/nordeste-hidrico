
import argparse
import sys

def main():
    parser = argparse.ArgumentParser(prog="hydro_platform", description="CLI da Plataforma Hídrica (MVP)")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_inmet = sub.add_parser("inmet", help="Executa fluxo do INMET (chuva)")
    p_inmet.add_argument("--uf", required=True, help="UF, ex.: PE")
    p_inmet.add_argument("--days", type=int, default=30, help="dias para trás (default=30)")

    p_sidra = sub.add_parser("sidra", help="Executa fluxo do SIDRA/PAM")
    p_sidra.add_argument("--produto", required=True, choices=["milho","feijao","mandioca"])

    p_secas = sub.add_parser("secas", help="Executa fluxo do Monitor de Secas")
    p_secas.add_argument("--year", type=int)
    p_secas.add_argument("--month", type=int)

    args = parser.parse_args()

    if args.cmd == "inmet":
        from hydro_platform.flows.flow_inmet import main as run
        sys.argv = ["flow_inmet", "--uf", args.uf, "--days", str(args.days)]
        run()
    elif args.cmd == "sidra":
        from hydro_platform.flows.flow_sidra_pam import main as run
        sys.argv = ["flow_sidra_pam", "--produto", args.produto]
        run()
    elif args.cmd == "secas":
        from hydro_platform.flows.flow_monitor_secas import main as run
        sys.argv = ["flow_monitor_secas"] + ([ "--year", str(args.year) ] if args.year else []) + ([ "--month", str(args.month) ] if args.month else [])
        run()
    else:
        parser.print_help()

if __name__ == "__main__":
    main()
