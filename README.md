# images


***in development***


- `hub_up.sh` Runs a kubernetes helm chart deploy using `values.yaml` on Nautilus.  See [official docs](https://ucsd-prp.gitlab.io/userdocs/jupyter/jupyterhub-service/) for details.
- `Dockerfile` + `jupyter-ai.yml` specify our custom image dependencies. Image built automatically by GitLab CI [see docs](https://ucsd-prp.gitlab.io/userdocs/development/gitlab/) on the [NRP GitLab instance](https://gitlab.nrp-nautilus.io/cboettig/images/) and GitHub Actions on the GitHub fork. 
- The TiTiler tile servers (`titiler.nrp-nautilus.io`, `titiler-stac.nrp-nautilus.io`) moved to [SchmidtDSE/titiler-nrp](https://github.com/SchmidtDSE/titiler-nrp) in December 2026, with their history.

