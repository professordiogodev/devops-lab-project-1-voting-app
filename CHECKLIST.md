# Project 1: Your Week Checklist

A week is long enough to get lost in. This page is your map. Tick the boxes as you go (this is the `CHECKLIST.md` of your fork: edit the file and change `[ ]` to `[x]`), and read the end-of-day routine out loud on Day 1: it is what keeps the week calm.

> [!TIP]
> **How to use it.** Do the items in order. If a day is going badly, do not skip ahead: shrink the problem. One service, one server, one command. The "you can show" line at the end of each day is how you know you are on track, and it is what you will say at the next stand-up.

---

## Before you start (30 minutes)

Do these once, today, so that nothing surprises you on Wednesday.

- [ ] I can log in to AWS from my terminal: `aws sts get-caller-identity` prints my user
- [ ] `terraform version` says **1.10 or newer**
- [ ] `ssh`, `git`, `curl` and Python 3 work in my terminal (WSL on Windows, my OrbStack machine on a Mac)
- [ ] I **forked** `devops-lab-project-1-voting-app` and cloned **my fork**
- [ ] I know my **handle** (`.lab/handle.sh` prints it) and I know my current public IP (`curl https://checkip.amazonaws.com`)
- [ ] I wrote my IP in `terraform/terraform.tfvars` (one line: `my_ip_cidr = "1.2.3.4/32"`, with **my** address), so I never retype it. When my network changes, I edit that line and run `terraform apply`
- [ ] I ran `./verify.sh` on the empty fork and saw it fail on the first AWS check. That is normal and it proves the checker works
- [ ] I cloned the application next to my project: `git clone https://github.com/professordiogodev/ironhack-project-1 app` and `git -C app checkout 2963841`
- [ ] I made a file called `notes.md` for "what went wrong and how I fixed it". Your submission asks for one of those stories

---

## Day 1: Understand it, plan it, build the network

**Morning: read before you build**

- [ ] I read the brief (in the course) once from top to bottom
- [ ] I opened `app/vote`, `app/worker` and `app/result` and found which **environment variables** each one reads, and what they use if the variable is missing
- [ ] I can say in one sentence **why** the services are grouped the way they are (web, worker, data)
- [ ] I drew my plan on paper: three machines, who talks to whom, on which port
- [ ] I wrote my **security group table**: for each rule, who is allowed in, on which port, and why

**Afternoon: Terraform**

- [ ] I read every file in `terraform/` and I know what each `TODO` asks for
- [ ] The private subnets, the NAT Gateway and the routes are written
- [ ] The worker and data security groups are written (rules point to **security groups**, not CIDR blocks)
- [ ] The two other servers are written, with a size I can defend
- [ ] `terraform plan` makes sense when I read it, and then `terraform apply` works
- [ ] I can `ssh` into the `web-server`

**You can show:** the network and three servers exist, you can SSH to the public one, and your drawing and security group table exist (paper is fine).

---

## Day 2: Reach every server and run the data tier

- [ ] I can SSH to the **worker** and **data** servers **through the jump host** (`ssh -J` or a `ProxyCommand`)
- [ ] Redis is installed on the data server and listens on its **private** address, not only on `127.0.0.1`
- [ ] PostgreSQL is installed, listens on its private address, and allows only the two subnets that need it
- [ ] `redis-cli -h <data ip> ping` answers `PONG` from the `web-server`
- [ ] PostgreSQL answers from the `worker-server` and **times out from my laptop** (that is the point)
- [ ] I decided how `redis` and `db` will resolve (hosts file or variables in the unit) and I wrote down why

**You can show:** `redis-cli ping` from the web server, PostgreSQL reachable from the worker and unreachable from your laptop.

---

## Day 3: Services, a vote, and the script

**The services, by hand first**

- [ ] The **worker** builds (`dotnet publish`) and runs under systemd as its own user
- [ ] **vote** runs from a virtual environment under systemd, on port 80, as a non-root user
- [ ] **result** runs under systemd on port 8080
- [ ] I cast a vote and **saw it on the result page** (the whole journey works)
- [ ] I rebooted a server and its service came back by itself
- [ ] There is one unit file per service in `systemd/`, each with a non-root `User=` and `Restart=on-failure`

**Then automate**

- [ ] `deploy.sh` configures data, then worker, then web, with a health check after each tier
- [ ] It exits with an error if something fails, and running it **twice** changes nothing and breaks nothing
- [ ] My own `README.md` explains how to provision, deploy and reach the private servers (replace the starter kit's README; copy it to `docs/starter-kit.md` first if you want to keep it)

**You can show:** a vote on the result page, a rebooted server whose service came back, and `deploy.sh` running end to end at least once.

---

## Day 4: Freeze, rebuild, prepare

Today you stop adding things. The goal is a project that works **from scratch**.

- [ ] I **destroyed everything** and rebuilt it following **only my README**. If I had to remember something that is not in the README, I added it
- [ ] `./verify.sh` ends with **ALL CHECKS PASSED** (or I know exactly why a line is red, and I can explain it)
- [ ] My architecture diagram is in `docs/` or in the README, and it shows the three servers, the services, the subnets and the firewall rules
- [ ] I answered the questions in `SUBMISSION.md`
- [ ] I have my 7-minute presentation ready (see below)
- [ ] Optional: I opened my pull request to the original project

**You can show:** a destroy-and-rebuild that worked from the README alone.

**The 7-minute presentation**

- [ ] **The architecture** (1 min): the diagram, which services share a machine and why
- [ ] **A vote's journey** (2 min): for each arrow, the protocol, the port and the firewall rule
- [ ] **The live demo** (3 min): cast a vote, show that the private servers have no public IP, SSH through the jump host and run `journalctl -u worker`, stop the worker, vote, start it again, and say what happens to the votes
- [ ] **What I would do differently** (1 min): which part of `deploy.sh` I would hate to maintain for fifty servers

---

## Day 5: Wrap up in the morning, present in the afternoon

**Morning: a normal work day, to finish the project**

- [ ] I fixed what is still red in `./verify.sh`, or I can explain why it is
- [ ] I rehearsed the demo once, out loud, with a timer. If something works, I do not "improve" it now
- [ ] The `verify.sh` output is pasted in `SUBMISSION.md` and the questions are answered
- [ ] I pushed my last commit, and my fork is **public**
- [ ] I submitted the **URL of my fork** in the LMS, **before** my presentation slot

**Afternoon: presentations**

- [ ] I presented (7 minutes, then 3 of questions)
- [ ] After the presentation: `./teardown.sh`, then I emptied my state bucket (all versions) and deleted it, and deleted `votingapp.pem` and `.secrets/`
- [ ] `./verify-teardown.sh` ends with **TEARDOWN VERIFIED**, and I pasted it in `SUBMISSION.md`

---

## The end-of-day routine (every day, 15 minutes)

Do this before you close the laptop. It costs 15 minutes and saves hours.

1. **Run `./verify.sh`.** It is fine if it is red. Know **why**.
2. **Commit and push** with a clear message ("Add security groups for redis and worker"), not "stuff".
3. **Write tomorrow's first step** at the top of `notes.md`.
4. **Decide about the bill.** The NAT Gateway and three servers cost about ten cents an hour. Either `terraform destroy` (and rebuild in the morning, which is great practice), or keep it running **on purpose**.
5. **Check you did not commit** a `.pem`, a state file or a password. If you did, treat it as leaked.

## The one-minute stand-up (every morning)

- What did I finish since yesterday?
- What am I working on today?
- Is anything blocking me? (Say what you tried, not only what failed.)

## If you are stuck

1. Read the error out loud, word by word.
2. Make it smaller: one service, one server, one command.
3. Check the usual suspects: a typo, the wrong folder, your public IP changed, a security group or port, a file saved but not applied.
4. Search the exact error, and if you ask an AI, paste the error **and what you already tried**, and be sure you can explain the answer.
5. **After 20 minutes without progress, ask a person.** It is the rule of the course, not a weakness.
