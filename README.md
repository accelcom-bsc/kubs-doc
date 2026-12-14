# kubs documentation

The documentation site of [kubs](https://gitlab.bsc.es/accelcom/releases/dmr/tools/kubs),
a workload emulator for Slurm on Kubernetes. Built with
[Hugo](https://gohugo.io/) and the [Hextra](https://imfing.github.io/hextra/)
theme, published to GitHub Pages on each push to `master`.

## Run it locally

```sh
nix develop            # Hugo and Go (Hextra is a Hugo module)
hugo server            # http://localhost:1313/kubs-doc/
```

Without Nix, install Hugo (extended) and Go.

## Layout

- `content/_index.md`: the landing page.
- `content/docs/`: the documentation, one page per topic. A page with images
  is a directory with `index.md` and its images.
- `hugo.yaml`: site settings and menu.

## License

BSD 3-Clause, see [`LICENSE`](LICENSE).
