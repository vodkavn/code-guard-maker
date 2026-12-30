package probe

type seedRepository interface {
	FindByID(id int) (string, error)
}

func queryLoopSeed(repo seedRepository, ids []int) ([]string, error) {
	var out []string
	for _, id := range ids {
		row, err := repo.FindByID(id)
		if err != nil {
			return nil, err
		}
		out = append(out, row)
	}
	return out, nil
}
