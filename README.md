> **This repository is retired.** Project 1 now lives in a single repository, **[professordiogodev/ironhack-project-1](https://github.com/professordiogodev/ironhack-project-1)**: the application, the checker, the questions and the starter files. Fork that one, not this.

<p align="center"><img src="assets/banner.svg" alt="Project 1 Starter Kit: The Voting App Checker" width="100%"></p>

| | |
|-|-|
| **Time** | 5 days (project) |
| **Cost** | a few cents per hour while it runs (three servers and a NAT Gateway); destroy it every evening |
| **You need** | An AWS administrator user, the AWS CLI v2, Terraform 1.10 or newer, git, curl and ssh |

## How this lab works

1. **Fork** this repository to your own GitHub account (button at the top right).
2. Clone **your fork** in your Ubuntu environment (WSL on Windows, your OrbStack machine on Mac).
3. Read the lab below (the same text is in [`LAB.md`](LAB.md)) and follow the mission. A word in angle brackets in a command, like `<handle>` or `<id>`, is a placeholder: replace it, brackets included, with your own value.
4. Answer the questions in [`SUBMISSION.md`](SUBMISSION.md). Where a question asks for output, paste it in a code block. No screenshots needed.
5. Commit and push. Open the **Actions** tab of your fork (click *I understand my workflows, go ahead and enable them* the first time). The **Lab check** shows what is still missing.
6. When the check is green, **submit the URL of your fork** in the course platform.

> [!NOTE]
> The check only looks at your answers and any files the lab asks you to commit. Your instructor reads your work and may ask you to explain any line.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

**In short:** this repository is where your Project 1 lives. It does not tell you what to build (the **brief** in the course does that); it gives you a checker that tests your real AWS setup and your live app, the questions you hand in, and a teardown proof.

| You start with | You finish with |
|----------------|-----------------|
| this fork: `verify.sh`, `SUBMISSION.md`, `teardown.sh`, `verify-teardown.sh`, and starters with `TODO`s in `terraform/`, `deploy.sh` and `systemd/` | your whole project in it (`terraform/`, `deploy.sh`, `systemd/`, `README.md`), `./verify.sh` green, `SUBMISSION.md` answered, and everything destroyed |

## 🎬 The situation

<p align="center"><img src="assets/gifs/situation.gif?v=30c755c3" width="300" alt="Animation: five services, three machines"></p>

A small company ran its team votes from one laptop under a desk. The laptop died, and nobody remembered how the five services were started. You rebuild the app on AWS, as code, so that anyone can recreate it in minutes, and then you prove you can destroy it.

## What this is

Project 1 is a whole week of building, so there is no step-by-step lab. The **brief** (in the course) tells you what to build: the Example Voting App, five services on three AWS servers, with Terraform. This repository gives you the three things every serious project needs next to the code:

| File | What it does |
|------|--------------|
| `verify.sh` | Reads your repository, **your real AWS account and the live app**, and prints PASS or FAIL for about 35 requirements: subnets and routes, one security group per machine that trusts only its callers, no public IP on the private machines, remote state, no secrets in git, and then a real vote cast on the vote page that must show up on the result page |
| `SUBMISSION.md` | The questions you answer when you hand in the project, with pasted output and no screenshots |
| `teardown.sh` and `verify-teardown.sh` | Destroy it and **prove** nothing is left running (a NAT Gateway bills every hour) |
| `terraform/`, `deploy.sh`, `systemd/` | **Starters**: the plumbing and one worked example in each (just a folder: you write one unit file per service), with numbered `TODO`s for the rest (the brief lists what is done and what is yours). Open them with `nano` or VS Code and read them before you write anything |
| `CHECKLIST.md` | The same day-by-day checklist as the course page **Project 1: Your Week Checklist**. Tick the boxes as you go |

> [!IMPORTANT]
> **Your mission**
> - Fork this repository: it is also where your project lives (`terraform/`, `deploy.sh`, `systemd/`, `docs/`, `README.md`)
> - Build the three servers and get a vote to travel across all of them (read the brief first)
> - Run `./verify.sh` often. It is the same list your instructor uses. Fix what is red.
> - Optional: open one pull request to the upstream project (see the brief)
> - On the last day answer `SUBMISSION.md`, destroy everything and paste `./verify-teardown.sh`

**Time:** 5 days (project) | **Cost:** a few cents per hour while it runs (three servers and a NAT Gateway); destroy it every evening | **You need:** an AWS administrator user, the AWS CLI v2, Terraform 1.10 or newer, git, curl, ssh and Python 3.

<p align="center"><img src="assets/divider.svg" alt="" width="100%"></p>

## Rules the checker relies on

> [!WARNING]
> **Do not delete or edit the `.lab/` folder.** It holds the checker and `.lab/handle.sh`, which prints your handle. Your Terraform and the checker both depend on it.

1. Your whole class shares one AWS account, so tag everything with the project **and your handle**: your IAM user name in lowercase, printed by `.lab/handle.sh`. **This is already done for you** in `terraform/providers.tf`; it looks like this (do not remove it):

   ```hcl
   data "external" "me" {
     program = ["bash", "${path.module}/../.lab/handle.sh", "--json"]
   }

   provider "aws" {
     region = var.region
     default_tags {
       tags = { Project = "votingapp", student = data.external.me.result.student }
     }
   }
   ```

   The checker and the teardown proof find **your** resources by these two tags and never look at your classmates'. Names that are shared by the whole account also need your handle: call the key pair `votingapp-<your handle>` and the state bucket `votingapp-tfstate-<your handle>-<account id>`.
2. Name the servers (tag `Name`) `web-server` (the `vote` and `result` apps), `worker-server` and `data-server` (Redis and PostgreSQL). The vote page answers on port 80 and the result page on port 8080.
3. Put all Terraform in `terraform/`. Keep the private key (`*.pem`), the state and your secrets out of git (`.gitignore`).
4. Choose one region (`us-east-1` is the default in the starter) and set it **in Terraform only**, as the default of the `region` variable. `verify.sh` and `verify-teardown.sh` read the region from your Terraform, so your servers cannot be hidden from them. Your own `aws` commands need the same region: `export AWS_DEFAULT_REGION=<your region>`.
5. Deploy the application from **`https://github.com/professordiogodev/ironhack-project-1`**, commit **`2963841`**, so that everybody runs the same code. This is a copy of the Example Voting App with fixes (the apps read their settings from environment variables and use current runtimes). **Do not use `dockersamples/example-voting-app` or its old commit `63e9150`**: it needs a different .NET and its hosts and passwords are fixed in the code, so this lab's starter and checker are not built for it.

## Get the application's code (Day 1)

The application is **not** in this repository: `deploy.sh` fetches it onto the servers. But you must read it before you design anything, so clone it next to your project. The `app/` folder is already in `.gitignore`, so it never ends up in your own repository:

```bash
git clone https://github.com/professordiogodev/ironhack-project-1 app
git -C app checkout 2963841
```

Now `app/vote`, `app/worker` and `app/result` exist on your machine. The comments in `deploy.sh` and in the brief refer to them.

## Your own README

This `README.md` is the lab text. Your project needs **its own** README (how to provision, deploy and reach the private servers, plus your diagram). When you write it on Day 3, replace this file. If you want to keep the original, copy it to `docs/starter-kit.md` first.

## Recon: run the checker on your empty fork

<p align="center"><img src="assets/gifs/recon.gif?v=6978f13e" width="640" alt="Terminal: an empty fork, so verify fails on the missing Terraform, backend and systemd units"></p>

<p align="center"><img src="assets/gifs/verify.gif?v=c7efb037" width="640" alt="Terminal: the checker passes 36 of 36 on three servers, including a real vote that travels from the vote page through Redis and the worker to PostgreSQL and the result page"></p>

```bash
./verify.sh
```

It needs working AWS credentials (`aws sts get-caller-identity`), Python 3 and curl. Before anything is built it fails on the first AWS check; that is normal. As you build, the list turns green from the top.

> [!NOTE]
> **Think** `verify.sh` checks that the data server has *no public IP*, then that its private address times out from your laptop, and then that a vote still travels through it. Why are all three needed? What could make the first two true and the third false?

## Your IP changes

Your SSH rule allows **one address** (your public IP as `/32`). If your network changes (home, café, mobile) SSH silently times out. The fix is a variable you update, not `0.0.0.0/0`.

> [!NOTE]
> **Think** What would an attacker do with port 22 open to the world? Why does a jump host in front of the private servers make this a smaller problem?

## Tearing down

```bash
./teardown.sh
./verify-teardown.sh
```

Empty and delete your state bucket (all versions) after the destroy has finished, delete `votingapp.pem` and `.secrets/`, and paste the output of `./verify-teardown.sh` in `SUBMISSION.md`. It must end with **TEARDOWN VERIFIED**.

<!-- teardown:start (generated by labs.py, do not edit) -->
## Tear down (mandatory)

<p align="center"><img src="assets/gifs/teardown.gif?v=54253ad1" width="640" alt="Terminal: terraform destroy removes 38 resources and verify-teardown prints TEARDOWN VERIFIED 8 of 8"></p>

Resources left behind cost money, keep doors open and pollute the next lab. Removing what you created is part of the job, so it is part of the submission: **you must prove it is gone**.

Do this **last**, after you have pasted your `verify` output into `SUBMISSION.md` (once you tear down, the lab can no longer be verified).

1. In `terraform/` run `terraform destroy`. Delete the state bucket only after the destroy has finished (empty it, including all versions, then remove it). Delete `votingapp.pem` and the `.secrets/` folder.

Then run the proof:

```bash
./verify-teardown.sh
```

It prints a list of checks and must end with **TEARDOWN VERIFIED**. If it reports leftovers, remove them and run it again. Paste the full output in your submission.
<!-- teardown:end -->

<!-- submission:start (generated by labs.py, do not edit) -->
## 📬 Submission

Answer the questions in `SUBMISSION.md` in **your fork** (paste output in code blocks where asked), push, then submit the **URL of your fork**.

**Files to commit**

- `terraform/` with all your `.tf` files, `deploy.sh`, `systemd/` (one unit per service), `README.md` and a diagram in `docs/` or the README

**Questions to answer**

1. Draw the path of one vote: browser, the vote service on the web server, Redis on the data server, the worker, PostgreSQL on the data server, the result service on the web server, browser. For each arrow say the protocol, the port and which security group rule allows it.
2. By default the apps look for the hosts `redis` and `db` and for the user and password `postgres`, and they can be told otherwise through environment variables. How did you make them find the data server on three machines, and why that way? What would you do about the default password, and where must a real one never be written? What did you try first and what went wrong?
3. Run `./deploy.sh` twice and paste the end of both. What did you do to make the second run safe? Which parts of your deployment are still manual or fragile? What would you want a tool to do for you?
4. (Optional: only if you opened one.) Paste the link to your pull request to `dockersamples/example-voting-app`. What did you change and why? What did you check on the open issues and pull requests before you started? How did you test it on your servers, and what did you not test? What might a maintainer push back on?
5. Paste the output of `./verify.sh`. It must end with **ALL CHECKS PASSED**.
6. **Tear down.** Paste the output of `./verify-teardown.sh`. It must end with **TEARDOWN VERIFIED**.
<!-- submission:end -->
