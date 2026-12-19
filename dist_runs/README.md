# dist_runs — 여러 계정에서 나눠 돌리기

sdevice가 한 계정에서 동시에 5개까지만 실행돼서(라이선스 제한), 오래 걸리는 노드를 다른 계정에서
SWB 없이 돌리고 결과(.plt)만 git으로 되돌려 받기 위한 폴더입니다.

지금 들어 있는 케이스는 **NMOS sat 14개** (SWB 노드 n104–n110, n172–n178)입니다.
SWB가 만든 `ppN_des.cmd/.par`를 그대로 가져와 NMOS 캘리브레이션 값만 바꾼 것이라
bias 경로와 mesh는 원래 노드와 같습니다.

| 노드 | 내용 | 온도 |
|---|---|---|
| n104–n110 | NMOS W10/L20 sat (Ieff bias points) | 30, 50, 70, 90, 110, 130, 150 °C |
| n172–n178 | 같은 것, mobility 온도 의존성 제거 (satT0) | 30 … 150 °C |

> `nmos_params.json`의 값은 **잠정값**입니다 (`_status` 참고). 캘리브레이션이 확정되면
> 메인 계정에서 값을 고치고 `python3 make_cases.py`를 다시 돌린 뒤 push 하세요.
> 입력이 바뀌면 이전 결과는 자동으로 "STALE"로 걸러집니다.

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
python3 ../figs/make_figs.py       # 그림 다시 그리기
```

- `collect.sh`는 브랜치를 바꾸거나 merge commit을 만들지 않고, `results/` 아래 파일만 가져옵니다.
- `merge_results.py`는 .plt만 바꿉니다. SWB의 노드 상태와 `ppN_des.*`는 예전 실행 그대로
  남으므로, SWB에서 그 노드를 다시 돌리면 덮어써집니다.

## 다른 노드도 나누고 싶을 때 (메인 계정)

```bash
python3 make_cases.py 98 99 100     # 단일 소자 노드 번호 (PMOS는 값 변경 없이 복사)
git add dist_runs/cases && git commit -m "dist_runs: more cases" && git push
```

mixed-mode 인버터 노드(inv3–inv6)는 지원하지 않습니다.
