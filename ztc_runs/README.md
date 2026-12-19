# ztc_runs — ZTC 원인 판별(A) + NBTI→ZTC drift(B), 1순위 run

계획서 "TCAD 추가 run 계획" (2026-12-19)의 1순위 run을 서버 두 대에 나눠 돌리기 위한 폴더입니다.
`dist_runs/`와 같은 방식입니다. SWB 없이 sdevice를 직접 돌리고, 결과 `.plt`만 git으로 받습니다.

## 케이스 (`python3 make_cases.py`로 생성, 순서는 `cases/ORDER`)

| 이름 | 내용 | 수 |
|---|---|---|
| `chk_R0`, `chk_R6e5` | Resist 단위 점검: PMOS L20 lin, Vd = −0.1 V, Vg → −6 V, 30 °C (메인 계정에서 먼저 돌림, ORDER에 없음) | 2 |
| `base_P_T150` | PMOS default 150 °C (SWB n100이 실패해서 다시 돌림) | 1 |
| `B_P_dN<ΔN>_T<T>` | NBTI: 계면 Charge Conc = 1.21e12 + ΔN (ΔN = 2.4e10 / 5.4e10 / 1.01e11 / 3.0e11) | 16 |
| `A3_<P/N>_s<s>_T<T>` | mobility 온도 지수 × s (ConstantMobility Exponent 2.5/2.2, Lombardi k 1/1), s = 0.5, 0.25 | 16 |
| `A1_<P/N>_R<R>_T<T>` | source·drain에 Resist = 2e5 / 6e5 / 2e6 Ω·µm (PMOS W20: 10/30/100 kΩ, NMOS W10: 20/60/200 kΩ) | 24 |

- 온도는 30 / 70 / 110 / 150 °C이고, bias는 기존 I_eff용 13점(sat deck)과 같습니다.
- 기준 deck은 "TCAD default"(hole Lombardi k = 1)입니다. PMOS는 SWB 노드 94(`../pp94_des.*`),
  NMOS는 최종 calibration(Qf 8.9e11, μmax_e 220)인 `../dist_runs/cases/n104_*`입니다.
- PMOS 150 °C에서는 posemi0036이 423 K에서 수렴시킨 수치 설정을 씁니다(ErrRef, MinStep 1e-9,
  Iterations 20, Vg −3/Vd −1.5 → Vg −1.5/Vd −3 구간 분할).
- 두 deck 모두 AreaFactor가 없는 2D라 전류는 µm당이고, Resist 단위는 Ω·µm입니다.
- default 기준점: PMOS 30/70/110 °C는 SWB `n94/n96/n98_des.plt`,
  NMOS 30/70/110/150 °C는 `../nmos_calib/sat_rerun/n104/n106/n108/n110_des.plt`입니다.
- Resist를 넣은 run은 plt에 OuterVoltage(인가 전압)와 InnerVoltage(소자 단자)가 따로 나옵니다.
  후처리에서는 OuterVoltage 기준으로 bias 점을 찾아야 합니다.

## 다른 서버에서 (절반 돌리는 쪽)

```bash
git clone git@github.com:mins162/TP_Calib.git      # 이미 있으면: cd TP_Calib && git pull
cd TP_Calib/ztc_runs
nohup ./run.sh 2 2 5 > run_2of2.log 2>&1 &          # 2대 중 2번째 몫, 5개씩 동시 실행
# 끝나면 (중간에 해도 됨)
./push_results.sh                                     # results/를 ztc/<계정이름> 브랜치로 push
```

- 메인 서버(posemi01, posemi0028)는 `./run.sh 1 2 5`로 나머지 절반을 돌립니다.
- 이미 결과가 있는 케이스는 건너뜁니다. 끊기면 같은 명령을 다시 치면 됩니다.
- 수렴에 실패하면 fallback deck을 차례로 돌립니다 (물리는 같고 bias 경로·수치 설정만 다름, 150 °C용 수치 설정):
  - `_alt.cmd`: (V/2, V) 점을 꺼진 상태에서 구함 (drain 먼저, 그다음 게이트를 켬)
  - `_alt2.cmd`: alt와 같게 시작하고 이후 |Vg|가 커지는 방향으로만 감. (−2, −2) 점(VDD 2 V, I_eff에 안 씀)은 뺌
  - `_alt3.cmd`: alt2와 같되 처음에 게이트를 먼저 −1.5 V로 올린 뒤 drain을 −3 V로 감
  
  결과 `.info`의 `deck=`에 어느 deck인지 남습니다. 실패한 deck의 출력은 `work/<case>/failed_<deck>/`에 남고,
  `./run.sh`를 다시 치면 이미 실패한 deck은 건너뜁니다.
- **실행 중에 스크립트를 제자리에서 고치지 마세요** (돌고 있는 bash가 바뀐 내용을 이어 읽어 깨집니다). `git pull`은 괜찮습니다.
- 라이선스 오류가 나면 90초 쉬고 최대 60번(약 90분) 다시 시도합니다. 수렴 실패는 다시 시도하지 않습니다.
  두 서버가 같은 라이선스 서버를 쓰면 동시 실행 수 한도를 나눠 쓰게 됩니다.
- GitHub push 권한이 없으면 `ztc_runs/results/` 폴더만 메인 계정으로 복사해도 됩니다.

## 메인 계정에서 (합치는 쪽)

```bash
cd TP_Calib/ztc_runs
./collect.sh          # 모든 ztc/* 브랜치에서 results/ 파일만 가져옴
```
