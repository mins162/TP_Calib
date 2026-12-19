# dist_runs — 여러 계정에서 나눠 돌리기

sdevice가 한 계정에서 동시에 5개까지만 실행돼서(라이선스 제한), 오래 걸리는 노드를 다른 계정에서
SWB 없이 돌리고 결과(.plt)만 git으로 되돌려 받기 위한 폴더입니다.

지금 들어 있는 케이스는 **NMOS sat 14개** (SWB 노드 n104–n110, n172–n178)입니다.
현재 덱(`IdVg_des.cmd`, `sdevice.par`)을 전처리한 파일을 그대로 가져온 것이고,
구조 파일과 파라미터 파일의 경로만 바꿨습니다.

**NMOS 캘리브레이션 값 (최종, 2026-12-19): Qf = 8.9e11 cm⁻², 전자 mumax = 220 cm²/Vs**
(11/19 W10/L10, Vd = 5 V Id-Vg에 맞춤).

| 노드 | 내용 | 온도 |
|---|---|---|
| n104–n110 | NMOS W10/L20 sat (Ieff bias points) | 30, 50, 70, 90, 110, 130, 150 °C |
| n172–n178 | 같은 것, mobility 온도 의존성 제거 (satT0) | 30 … 150 °C |

> 처음 올린 케이스(커밋 fcd6644)는 잠정값(Qf 0.93e12, mumax 200)이었습니다. 그 케이스로
> 돌린 결과는 Ieff가 최종값보다 약 5 % 낮고, 병합할 때 자동으로 "STALE"로 걸러집니다.
> 덱이 다시 바뀌면 메인 계정에서 `python3 make_cases.py`를 돌려 케이스를 새로 만들고
> push 하세요.

## 다른 계정에서 (돌리는 쪽)

```bash
git clone git@github.com:mins162/TP_Calib.git
cd TP_Calib/dist_runs
./run.sh 2 3          # 3개 계정 중 2번째 몫, 5개씩 동시 실행
./push_results.sh     # 결과를 runs/<계정이름> 브랜치로 push
```

- `./run.sh K N [P]`: N개 계정 중 K번째 몫을 P개씩(기본 5) 돌립니다. 인자 없이 쓰면 전부.
- Sentaurus 환경(`sdevice`가 PATH에 있음)이 필요합니다. 노드 하나에 25–55분.
- 이미 결과가 있는 케이스는 건너뛰므로 중간에 끊겨도 다시 `./run.sh`만 치면 됩니다.
- 라이선스 오류가 나면 90초 쉬고 최대 5번 다시 시도합니다.
- GitHub push 권한이 없으면 `dist_runs/results/` 폴더만 복사해서 메인 계정의
  같은 위치에 넣어도 됩니다.
- 로그와 .tdr은 `work/`에 남고 git에는 올라가지 않습니다.

## 메인 계정에서 (합치는 쪽)

```bash
cd TP_Calib/dist_runs
./collect.sh                       # 모든 runs/* 브랜치에서 results/ 파일만 가져옴
python3 merge_results.py           # 무엇이 들어갈지 확인 (dry run)
python3 merge_results.py --apply   # results/nN_des.plt -> ../nN_des.plt (기존 파일은 backup/에 보관)
python3 plot_results.py            # 받은 결과 확인용 그림 (results_plot.png)
python3 ../figs/make_figs.py       # 발표용 그림 다시 그리기
```

- `collect.sh`는 브랜치를 바꾸거나 merge commit을 만들지 않고, `results/` 아래 파일만 가져옵니다.
- `merge_results.py`는 .plt만 바꿉니다. SWB의 노드 상태와 `ppN_des.*`는 예전 실행 그대로
  남으므로, SWB에서 그 노드를 다시 돌리면 덮어써집니다.

## 다른 노드도 나누고 싶을 때 (메인 계정)

```bash
python3 make_cases.py --src .. 98 99 100   # ../ppN_des.cmd/.par (SWB가 전처리한 파일)에서 생성
git add dist_runs/cases && git commit -m "dist_runs: more cases" && git push
```

`make_cases.py`의 기본 소스는 `../nmos_calib/sat_rerun/`(현재 덱을 전처리한 NMOS sat 노드)입니다.
mixed-mode 인버터 노드(inv3–inv6)는 지원하지 않습니다.
