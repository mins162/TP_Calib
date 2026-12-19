# remote_run — 다른 계정에서 돌리는 PMOS 온도 sweep

TP_Calib 캘리브레이션(Qf 1.21e12, Dit 1.5e12, Mob 0.15)에 **hole mobility 온도 지수 조정값**을 넣어
PMOS를 온도별로 돌리는 독립 실행 폴더입니다. SWB 없이 `sdevice`만 있으면 됩니다.
grid 파일이 폴더 안에 들어 있어서 TP_Calib 본체(459 MB)는 필요 없습니다.

가장 오래 걸리는 **sat 7개 온도**(RO delay·ZTC 계산용, 노드당 17~40분)를 이 폴더로 넘기는 것이 목적입니다.

## 1. 받기 (다른 계정)

```bash
git clone --single-branch --branch remote-run https://github.com/mins162/TP_Calib.git TP_remote
```

```bash
cd TP_remote/remote_run
```

Sentaurus 환경(`sdevice`가 PATH에 있고 그 계정의 라이센스 변수가 설정된 상태)에서 실행합니다.

## 2. 실행

```bash
./run.sh sat <k> <Exponent> <동시 실행 수>
```

- `<k>`, `<Exponent>`: 원래 계정의 지수 scan에서 정해지는 값. 조정 전 기본값은 `1`, `2.2`.
- `<동시 실행 수>`: 그 계정에서 동시에 쓸 수 있는 sdevice 라이센스 수 (기본 5, 계정당 한도로 알려진 값).
- 온도를 따로 주지 않으면 30~150 °C 7개(303.15 … 423.15 K)를 돌립니다.
- 예: `./run.sh sat 3 2.2 5`
- 라이센스가 없어 시작하지 못한 케이스는 60초마다 최대 30번 다시 시도합니다.
- 이미 끝난 케이스는 건너뛰므로, 중간에 끊겨도 같은 명령을 다시 실행하면 됩니다.
- lin Id-Vg(측정 비교용, 9개 온도)도 필요하면 `./run.sh lin <k> <Exponent> <동시 실행 수>`.
- 특정 온도만: `./run.sh sat 3 2.2 2 303.15 403.15`
- 150 °C sat은 조정 전 조건에서 수렴 실패한 적이 있습니다. 실패해도 나머지는 그대로 쓸 수 있습니다.

## 3. 결과 확인

```bash
python3 summarize.py
```

- sat: 온도·VDD별 PMOS Ieff와, NMOS(`reference/nmos_ieff.csv`)를 합친 period 비율 P(T)/P(30 °C)를 출력합니다.
  대괄호 안은 조정 전 값입니다. 비율이 1을 지나는 VDD가 ZTC입니다.
- lin: 온도별 |Vth|, gm,max, |Id|(−6 V).
- 각 `results/<tag>/summary.csv`에 저장됩니다.

## 4. 결과 올리기

```bash
./push_results.sh
```

`results/`를 commit해서 `remote-run` 브랜치로 push합니다. 그 계정에 GitHub 쓰기 권한이 없으면
`/tmp/remote_run_results_<날짜>.tar.gz`로 묶어 주니, 그 파일을 원래 계정으로 넘기면 됩니다.

## 5. 원래 계정에서 합치기

```bash
cd ~/STDB/TP_Calib && git fetch origin remote-run && git merge --allow-unrelated-histories --no-edit origin/remote-run
```

- `remote-run`은 이 폴더만 담은 별도 히스토리라서 `--allow-unrelated-histories`가 필요합니다.
- `remote_run/` 아래 파일만 추가되므로 기존 TP_Calib 파일과 충돌하지 않습니다.
- tarball로 받았다면, 위 merge 후에: `tar xzf <파일> -C ~/STDB/TP_Calib/remote_run`
- 합친 뒤 `python3 remote_run/summarize.py`로 같은 표를 다시 볼 수 있습니다.

## 폴더 구성

| 경로 | 내용 |
|---|---|
| `run.sh`, `run_one.sh` | 온도별 케이스 생성·병렬 실행 |
| `templates/` | sat(W20/L20, n94 deck), lin(W10/L10, n111 deck)에서 만든 sdevice deck |
| `grid/` | `n32_fps.tdr`(L20), `n4_fps.tdr`(L10) — TP_Calib의 sprocess 결과 그대로 |
| `reference/` | NMOS Ieff(n104~n110), 조정 전 PMOS Ieff(n94~n99) |
| `summarize.py` | 결과 요약 (numpy 불필요) |
| `results/<mode>_k<k>_e<E>/T<온도 K>/` | `case_des.plt`, `run.out`, `status.txt` |

## 파라미터 정의

hole(두 번째 값)만 바꿉니다. 303.15 K(캘리브레이션 온도)에서의 mobility가 그대로 유지되도록 `C`와 `mumax`를 보정합니다.

- `EnormalDependence { k = 1, <k> ; C = 5.8e2, 2711·(303.15/300)^(k−1) }`
- `ConstantMobility { Exponent = 2.5, <Exponent> ; mumax = 1417, 470.5·(303.15/300)^(Exponent−2.2) }`
- 환경변수 `BSCALE`(기본 1)로 hole `B`(9.131e6)에 배율을 줄 수 있습니다.
- 환경변수 `THREADS`(기본 4): 케이스당 thread 수.

## dist_runs와의 관계

`main` 브랜치의 `dist_runs/`는 이미 있는 SWB 노드(현재 NMOS sat 14개)를 그대로 나눠 돌리는 폴더입니다.
이 `remote_run/`은 아직 SWB 노드가 없는 **PMOS 온도 지수 조정 케이스**를 `k`, `Exponent` 값만 받아 돌립니다.
폴더와 브랜치가 달라 서로 영향을 주지 않으며, 한 계정에서 둘을 같이 돌리면 라이센스 한도를 나눠 씁니다.
